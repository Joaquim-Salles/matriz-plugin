# Best Practices: Pipelines Multi-Step no Claude Code

> Guia formal de referencia para construir pipelines sequenciais confiaveis
> com subagents, hooks e skills no Claude Code.
> Baseado em 11 fontes oficiais da Anthropic (docs + blog posts, marco 2026).

---

## 1. Principios Fundamentais

### 1.1 Context window e o recurso mais importante

Performance degrada conforme o contexto enche. Cada subagent tem seu proprio contexto — usar multiplos subagents com escopo estreito e melhor que um unico com prompt gigante.

### 1.2 Graus de liberdade

Quanto mais critica a sequencia, menos liberdade dar ao agente:

| Liberdade | Quando usar | Exemplo |
|-----------|-------------|---------|
| **Alta** | Multiplas abordagens validas, decisao depende de contexto | "Pesquise sobre X" |
| **Media** | Padrao preferido existe, variacao aceitavel | "Use o framework Y, adapte ao contexto" |
| **Baixa** | Sequencia DEVE ser seguida, consistencia critica | Pipeline de contratacao, migrations, deploys |

**Regra:** pipelines multi-step sao SEMPRE low-freedom. Cada stage tem instrucao especifica e escopo estreito.

### 1.3 Plan-Validate-Execute

Padrao recomendado pela Anthropic para operacoes complexas:

1. **Plan** — agente cria um plano estruturado (arquivo .md ou .json)
2. **Validate** — script ou hook verifica o plano antes de executar
3. **Execute** — agente executa o plano validado

Quando usar: batch operations, mudancas destrutivas, regras de validacao complexas, operacoes de alto risco.

### 1.4 Verificacao intermediaria

> "Include tests, screenshots, or expected outputs so Claude can check itself.
> This is the single highest-leverage thing you can do."

Cada stage deve produzir um **artefato verificavel** (arquivo, output, relatorio) que o proximo stage consome e que o orquestrador pode validar.

---

## 2. Arquitetura de Pipeline

### 2.1 Multi-spawn sequencial

O padrao recomendado pela Anthropic para pipelines multi-step:

```
Orquestrador (command ou main session)
  |
  +-- spawn Agent A (Stage 1) --> salva output-1.md
  |     |
  |     +-- [Validacao: output-1.md existe e tem conteudo?]
  |
  +-- spawn Agent B (Stage 2, le output-1.md) --> salva output-2.md
  |     |
  |     +-- [Validacao: output-2.md existe e tem conteudo?]
  |
  +-- spawn Agent C (Stage 3, le output-1 + output-2) --> salva output-3.md
  |     |
  |     +-- [Validacao: output-3.md existe e tem conteudo?]
  |
  +-- Resultado final sintetizado pelo orquestrador
```

**Porque funciona:**
- Cada subagent tem escopo tao estreito que e dificil desviar
- Se um stage falha, re-spawna so ele — nao perde os anteriores
- Artefatos persistem em disco — auditaveis e reusaveis
- Contexto limpo por stage — sem degradacao de performance

**Documentacao oficial:**
> "For multi-step workflows, ask Claude to use subagents in sequence.
> Each subagent completes its task and returns results to Claude,
> which then passes relevant context to the next subagent."

### 2.2 Subagents vs Agent Teams vs Skills

| Mecanismo | Melhor para | Pipeline? |
|-----------|-------------|-----------|
| **Subagents** | Tarefas focadas, resultado importa, sequencial | SIM — multi-spawn sequencial |
| **Agent Teams** | Trabalho paralelo, discussao, coordenacao | NAO para pipelines sequenciais |
| **Skills com `context: fork`** | Stages auto-contidos, reutilizaveis entre projetos | SIM — alternativa ao subagent |

**Regra de decisao:**
- Stages SEQUENCIAIS que dependem um do outro → **subagents encadeados**
- Stages PARALELOS independentes → **agent teams** ou **subagents em background**
- Stages REUTILIZAVEIS entre projetos → **skills com `context: fork`**

### 2.3 Limitacoes criticas

1. **Subagents NAO spawnam outros subagents** — todo spawn vem do orquestrador
2. **Subagents NAO herdam historico** do orquestrador — passar contexto via arquivos ou prompt
3. **Agent Teams: 1 time por sessao**, sem aninhamento, lead fixo
4. **Teammates NAO acessam todas as MCP tools** — subagents sim

---

## 3. Agents Dedicados (`.claude/agents/`)

### 3.1 Porque usar agents em vez de prompts inline

| Prompt inline (Agent tool) | Agent dedicado (.md) |
|---------------------------|---------------------|
| Prompt no corpo do command | Arquivo reutilizavel |
| Sem controle de tools | `tools:` restringe ferramentas |
| Sem limite de turns | `maxTurns:` previne loops |
| Sem hooks escopados | `hooks:` no frontmatter |
| Sem memoria persistente | `memory: project` aprende entre sessoes |
| Sem controle de modelo | `model:` define tier |

### 3.2 Frontmatter completo de um agent

```yaml
---
name: stage-1-research
description: >
  Stage 1 do pipeline de contratacao. Identifica skills do cargo
  via pesquisa global. Use quando o command /contratar iniciar.
tools:
  - Read
  - Write
  - Glob
  - mcp__perplexity__perplexity_reason
  - mcp__perplexity__perplexity_search
disallowedTools:
  - Edit
  - Bash
  - Agent
model: inherit
permissionMode: acceptEdits
maxTurns: 30
memory: project
skills:
  - hr
hooks:
  PreToolUse:
    - matcher: "mcp__perplexity.*"
      hooks:
        - type: command
          command: "${CLAUDE_PLUGIN_ROOT}/scripts/validate-query.sh"
---

Voce e um pesquisador especializado. Sua UNICA tarefa e identificar
skills do cargo conforme descrito abaixo.

[instrucoes do stage]
```

### 3.3 Campos importantes por caso de uso

| Campo | Quando usar | Exemplo |
|-------|------------|---------|
| `tools` | Restringir o que o agent pode fazer | Stage de pesquisa: so Read + Write + Perplexity |
| `disallowedTools` | Bloquear ferramentas perigosas | Proibir Bash em stages de pesquisa |
| `maxTurns` | Prevenir loops infinitos | 30 turns para pesquisa, 50 para criacao |
| `permissionMode` | Controlar autonomia | `acceptEdits` para escrita, `plan` para read-only |
| `memory` | Aprendizado cross-session | `project` para memoria compartilhada no repo |
| `skills` | Injetar conhecimento de dominio | Skill do RH para o pipeline de contratacao |
| `hooks` | Validacao escopada ao agent | Validar queries antes de chamar Perplexity |
| `isolation` | Trabalho em codigo isolado | `worktree` para mudancas que podem conflitar |
| `background` | Execucao paralela | `true` para stages independentes |

### 3.4 Restricao de spawn (coordinators)

Para agents que coordenam outros agents:

```yaml
---
name: coordinator
tools: Agent(stage-1, stage-2, stage-3), Read, Write
---
```

Allowlist explicita: so pode spawnar os agents listados.
Omitir `Agent` do tools = agent NAO pode spawnar ninguem.

---

## 4. Hooks como Quality Gates

### 4.1 Hooks disponiveis para pipeline control

| Hook | Quando dispara | Bloqueia? | Uso em pipeline |
|------|---------------|-----------|-----------------|
| `SubagentStop` | Subagent termina | SIM (exit 2) | Validar output do stage antes de avancar |
| `TaskCompleted` | Task marcada completa | SIM (exit 2) | Verificar entregaveis antes de fechar task |
| `TeammateIdle` | Teammate vai parar | SIM (exit 2) | Manter teammate trabalhando se tem pendencia |
| `Stop` | Claude termina resposta | SIM (exit 2) | Prevenir conclusao prematura |
| `PreToolUse` | Antes de usar tool | SIM (deny) | Validar input antes de executar |
| `PostToolUse` | Depois de usar tool | NAO (feedback) | Validar output de ferramentas |
| `SubagentStart` | Subagent spawnado | NAO (inject ctx) | Injetar contexto adicional no spawn |

### 4.2 Exit codes

| Codigo | Efeito |
|--------|--------|
| **0** | Sucesso. JSON stdout parsed para decisoes |
| **2** | Erro bloqueante. Stderr vira feedback pro modelo. Acao bloqueada |
| **Outro** | Erro nao-bloqueante. Execucao continua |

### 4.3 Tipos de hook handler

| Tipo | Quando usar | Capacidade |
|------|------------|------------|
| `command` | Validacao deterministica (arquivo existe? tem N linhas?) | Shell script, rapido, sem IA |
| `http` | Webhook externo (CI, dashboard, notificacao) | POST para URL, async possivel |
| `prompt` | Validacao que requer julgamento (conteudo e relevante?) | Single-turn LLM, rapido |
| `agent` | Validacao complexa (rodar testes, inspecionar codebase) | Multi-turn LLM com Read/Grep/Glob |

### 4.4 Padrao: SubagentStop como quality gate

**hooks.json do plugin:**
```json
{
  "hooks": {
    "SubagentStop": [
      {
        "matcher": "lia-research.*",
        "hooks": [
          {
            "type": "command",
            "command": "${CLAUDE_PLUGIN_ROOT}/scripts/validate-stage-output.sh",
            "timeout": 30
          }
        ]
      }
    ]
  }
}
```

**validate-stage-output.sh:**
```bash
#!/bin/bash
INPUT=$(cat)
AGENT_TYPE=$(echo "$INPUT" | jq -r '.agent_type // empty')
CWD=$(echo "$INPUT" | jq -r '.cwd // empty')

RESEARCH_DIR="$CWD/.claude/research"

case "$AGENT_TYPE" in
  lia-research-skills)
    FILE="$RESEARCH_DIR/*/etapa-1-skills.md"
    MIN_LINES=10
    ;;
  lia-research-deepdive)
    FILE="$RESEARCH_DIR/*/etapa-2-deepdive.md"
    MIN_LINES=50
    ;;
  lia-research-nicho)
    FILE="$RESEARCH_DIR/*/etapa-3-nicho.md"
    MIN_LINES=10
    ;;
  lia-scorecard)
    FILE="$RESEARCH_DIR/*/scorecard.md"
    MIN_LINES=5
    ;;
  *)
    exit 0  # Agent nao monitorado, liberar
    ;;
esac

# Expandir glob
MATCHED=$(ls $FILE 2>/dev/null | head -1)

if [ -z "$MATCHED" ]; then
  echo "Arquivo esperado nao encontrado: $FILE" >&2
  echo "Salve o resultado da pesquisa antes de encerrar." >&2
  exit 2
fi

LINES=$(wc -l < "$MATCHED")
if [ "$LINES" -lt "$MIN_LINES" ]; then
  echo "Arquivo $MATCHED tem apenas $LINES linhas (minimo: $MIN_LINES)." >&2
  echo "A pesquisa parece incompleta. Continue trabalhando." >&2
  exit 2
fi

exit 0
```

### 4.5 Padrao: PreToolUse para validar queries

**No frontmatter do agent:**
```yaml
hooks:
  PreToolUse:
    - matcher: "mcp__perplexity.*"
      hooks:
        - type: command
          command: "${CLAUDE_PLUGIN_ROOT}/scripts/validate-query.sh"
```

**validate-query.sh:**
```bash
#!/bin/bash
INPUT=$(cat)
QUERY=$(echo "$INPUT" | jq -r '.tool_input.query // empty')

# Verificar se query esta em ingles (heuristica: sem acentos)
if echo "$QUERY" | grep -qP '[áéíóúãõçâêô]'; then
  echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Query deve ser em INGLES. Reescreva sem acentos/portugues."}}'
  exit 0
fi

# Verificar se inclui ano
if ! echo "$QUERY" | grep -qE '202[4-9]'; then
  echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Query deve incluir ano (2025 2026). Adicione."}}'
  exit 0
fi

exit 0
```

### 4.6 Padrao: Stop hook com prompt-based validation

Para prevenir que Claude encerre prematuramente:

```json
{
  "hooks": {
    "Stop": [{
      "hooks": [{
        "type": "prompt",
        "prompt": "Evaluate if Claude should stop: $ARGUMENTS. Check: are all pipeline stages complete? Are all expected files saved? Is there a summary ready for the user?"
      }]
    }]
  }
}
```

### 4.7 Padrao: Agent hook para verificacao complexa

Para validacoes que precisam inspecionar arquivos:

```json
{
  "hooks": {
    "SubagentStop": [{
      "matcher": "lia-criacao",
      "hooks": [{
        "type": "agent",
        "prompt": "Verify consistency between .claude/employees.json, .claude/agents/{id}.md, and .claude/skills/{id}/SKILL.md. Check: same ID in all 3, tier matches model, tools match, skills reference exists. Return ok:true if consistent, ok:false with details if not.",
        "timeout": 120
      }]
    }]
  }
}
```

---

## 5. Persistencia e Estado

### 5.1 Artefatos em disco (entre stages)

O mecanismo primario de state entre subagents e **arquivos em disco**:

```
.claude/research/{id-do-cargo}/
  etapa-1-skills.md        <-- Stage 1 escreve, Stage 2 le
  etapa-2-deepdive.md      <-- Stage 2 escreve, Stage 3 le
  etapa-3-nicho.md         <-- Stage 3 escreve, Stage 4 le
  scorecard.md             <-- Stage 4 escreve, Stage 5 le
  candidatos.md            <-- Stage 4 escreve, orquestrador le
```

**Vantagens:** auditavel, reusavel, sobrevive a crashes, proximo stage le diretamente.

### 5.2 Memoria persistente por agent

```yaml
memory: project  # .claude/agent-memory/<nome>/
```

Quando habilitado:
- Primeiras 200 linhas de `MEMORY.md` injetadas no system prompt
- Read/Write/Edit habilitados automaticamente
- Agent aprende entre sessoes (ex: "pesquisas sobre edtech sempre precisam cobrir LMS")

| Escopo | Localizacao | Quando usar |
|--------|-------------|-------------|
| `user` | `~/.claude/agent-memory/<nome>/` | Conhecimento universal do agent |
| `project` | `.claude/agent-memory/<nome>/` | Conhecimento especifico do projeto (versionavel) |
| `local` | `.claude/agent-memory-local/<nome>/` | Conhecimento local (nao versionavel) |

### 5.3 Contexto compartilhado via CLAUDE.md

CLAUDE.md e lido por TODOS os subagents no inicio. Usar para:
- Regras globais do pipeline
- Paths de referencia
- Convencoes de nomenclatura

NAO usar para instrucoes especificas de stage — essas vao no agent ou no prompt.

### 5.4 Injecao de contexto via SubagentStart

```json
{
  "hooks": {
    "SubagentStart": [{
      "matcher": "lia-.*",
      "hooks": [{
        "type": "command",
        "command": "echo '{\"hookSpecificOutput\":{\"additionalContext\":\"Leia .claude/research/ antes de comecar.\"}}'"
      }]
    }]
  }
}
```

---

## 6. Skills como Stages Reutilizaveis

### 6.1 Skill com `context: fork`

Alternativa a agents dedicados. A skill roda em subagent isolado:

```yaml
---
name: research-skills
description: >
  Stage 1: identifica skills de um cargo via pesquisa global.
  Usar quando o pipeline de contratacao precisa da etapa 1.
context: fork
agent: general-purpose
disable-model-invocation: true
allowed-tools: Read, Write, mcp__perplexity__perplexity_reason, mcp__perplexity__perplexity_search
hooks:
  PreToolUse:
    - matcher: "mcp__perplexity.*"
      hooks:
        - type: command
          command: "${CLAUDE_SKILL_DIR}/scripts/validate-query.sh"
---

# Stage 1: Identificar Skills do Cargo

[instrucoes do stage]
```

### 6.2 Quando usar skill vs agent

| Skill com `context: fork` | Agent dedicado |
|---------------------------|----------------|
| Stage e reutilizavel entre projetos | Stage e especifico deste projeto |
| Invocavel via `/nome` pelo usuario | Invocavel via `Agent` tool pelo orquestrador |
| Hooks e tools no frontmatter | Hooks e tools no frontmatter |
| Sem `memory` persistente | Com `memory` persistente |
| Sem `maxTurns` | Com `maxTurns` |

---

## 7. Command como Orquestrador

### 7.1 Estrutura de um command orquestrador

```yaml
---
description: Executa pipeline X com N stages sequenciais
argument-hint: "[argumentos]"
---

# /nome-do-pipeline

Pipeline de N stages sequenciais via subagents.

## Pre-requisitos

Verificar que arquivos X, Y, Z existem.

## Contexto compartilhado

Antes de comecar, montar bloco de contexto passado a TODOS os subagents:
- Dados do projeto
- Argumentos do usuario
- Paths de output

## Fluxo (multi-spawn sequencial)

### Stage 1 — [Nome] (1 subagent)

Spawnar agent `stage-1-nome` via Agent tool:
- Input: contexto compartilhado + argumentos
- Output esperado: `path/to/output-1.md`
- Validacao: arquivo existe com N+ linhas

### Stage 2 — [Nome] (1 subagent)

Spawnar agent `stage-2-nome` via Agent tool:
- Input: contexto compartilhado + output-1.md
- Output esperado: `path/to/output-2.md`
- Validacao: arquivo existe com N+ linhas

[... stages adicionais ...]

### Apresentar resultado

Ler outputs finais e apresentar ao usuario via AskUserQuestion.
```

### 7.2 Regras do orquestrador

1. **VALIDAR entre stages** — ler o output do stage anterior antes de spawnar o proximo
2. **RE-SPAWNAR se falhar** — se validacao falha, spawnar novamente (ate 2 retries)
3. **NUNCA pular stage** — mesmo que o output pareca obvio
4. **SEMPRE passar contexto** — cada stage recebe o que precisa via prompt ou arquivo
5. **CONFIRMAR antes de avancar** — para stages destrutivos (criar arquivos, modificar state)

---

## 8. Fallback e Resiliencia

### 8.1 Retry de ferramentas

```
Se perplexity_reason falhar (timeout, erro), tentar de novo ate 3 tentativas.
So cair para perplexity_search se falhar 3x seguidas.
Nesse caso, compensar com 2-3 search extras para cobrir profundidade perdida.
```

Incluir essa instrucao no prompt do subagent E no frontmatter como principio.

### 8.2 Reaproveitamento de pesquisa

Se a pasta de output ja existir com conteudo de sessao anterior:
1. Ler conteudo existente
2. Avaliar se ainda e valido (checar datas, completude)
3. Se valido: pular stage e avancar
4. Se parcial: complementar em vez de refazer

### 8.3 Recuperacao de crash

Como cada stage salva em disco, recuperacao e trivial:
1. Verificar quais arquivos de output existem
2. Identificar ultimo stage completo
3. Retomar do proximo stage

---

## 9. Estimativa de Custo

### 9.1 Tokens por padrao

| Padrao | Tokens estimados | Quando |
|--------|-----------------|--------|
| 1 subagent simples | 10-20k | Tarefa focada, poucas tools |
| 1 subagent com research | 50-100k | Perplexity research + consolidacao |
| Pipeline 5 stages | 150-250k | Pipeline completo como contratacao |
| Agent Team 3 teammates | 200-400k | Trabalho paralelo coordenado |

### 9.2 Otimizacao

- Usar `model: haiku` para stages de leitura/validacao
- Usar `model: inherit` (opus/sonnet) so para stages que exigem raciocinio
- `maxTurns: 30` previne loops que consomem tokens
- Stages de pesquisa consomem mais (Perplexity retorna textos longos)

---

## 10. Checklist de Implementacao

### Antes de construir o pipeline

- [ ] Identificar quantos stages sao necessarios
- [ ] Definir output esperado de cada stage (arquivo, formato, conteudo minimo)
- [ ] Decidir: agents dedicados ou skills com `context: fork`?
- [ ] Mapear dependencias entre stages (qual le o output de qual)

### Para cada stage

- [ ] Criar agent/skill com frontmatter completo
- [ ] Definir `tools` restritivas (so o que o stage precisa)
- [ ] Definir `maxTurns` realista
- [ ] Definir `permissionMode` adequado
- [ ] Escrever instrucoes com escopo estreito ("SUA UNICA TAREFA e...")
- [ ] Definir artefato de output (path, formato, conteudo minimo)

### Quality gates

- [ ] Hook `SubagentStop` validando output de cada stage
- [ ] Hook `PreToolUse` validando input de ferramentas criticas
- [ ] Logica de retry no orquestrador (re-spawn se validacao falha)
- [ ] `maxTurns` como safety net contra loops

### Persistencia

- [ ] Pasta de output definida (`.claude/research/`, `.claude/output/`, etc.)
- [ ] Formato de arquivo padronizado (markdown com headers por topico)
- [ ] `memory: project` se o agent precisa aprender entre sessoes
- [ ] Logica de reaproveitamento (pasta ja existe = ler antes de pesquisar)

### Teste

- [ ] Testar cada stage isoladamente (spawnar agent manual)
- [ ] Testar pipeline completo end-to-end
- [ ] Testar cenario de falha (stage falha, hook bloqueia)
- [ ] Testar cenario de reaproveitamento (rodar pipeline 2x)

---

## 11. Padroes de Referencia

### 11.1 Anti-padroes (o que NAO fazer)

| Anti-padrao | Problema | Solucao |
|-------------|----------|---------|
| Prompt gigante unico | Agent desvia, pula etapas, faz freestyle | Multi-spawn com escopo estreito |
| Sem validacao entre stages | Erro propaga silenciosamente | Hooks SubagentStop + validacao no orquestrador |
| Contexto via resumo | Perda de informacao na condensacao | Contexto via arquivos em disco |
| Agent sem restricao de tools | Pode fazer qualquer coisa, inclusive errar | `tools:` allowlist por stage |
| Sem maxTurns | Loop infinito consumindo tokens | `maxTurns: 30-50` como safety net |
| Instrucoes "siga o arquivo X" | Agent pode ignorar | Instrucoes inline + arquivo como referencia |
| Pesquisa sem persistencia | Refaz 30 buscas toda vez | Salvar em disco, reaproveitar |

### 11.2 Padroes recomendados

| Padrao | Fonte | Descricao |
|--------|-------|-----------|
| Multi-spawn sequencial | Docs: sub-agents | 1 subagent por stage, output validado entre stages |
| Plan-Validate-Execute | Blog: agent skills | Criar plano → validar com script → executar |
| Low-freedom stages | Blog: best practices | Instrucoes especificas, pouca margem de interpretacao |
| Artefatos verificaveis | Blog: agent skills | Cada stage produz output inspecionavel |
| Hook quality gates | Docs: hooks | SubagentStop + exit 2 = bloqueia e manda feedback |
| Agent-based verification | Docs: hooks | `type: agent` para validacoes que precisam ler arquivos |
| Memoria persistente | Docs: sub-agents | `memory: project` para aprendizado cross-session |
| Banco de candidatos | Pattern custom | Pesquisa salva em disco, reusavel sem refazer |

---

## 12. Fontes

| # | Tipo | URL | Topico principal |
|---|------|-----|-----------------|
| 1 | Doc | code.claude.com/docs/en/ | Overview geral |
| 2 | Doc | code.claude.com/docs/en/skills | Skills, context:fork, allowed-tools |
| 3 | Doc | code.claude.com/docs/en/sub-agents | Subagents, chaining, maxTurns, memory |
| 4 | Doc | code.claude.com/docs/en/agent-teams | Teams, tasks, TeammateIdle, TaskCompleted |
| 5 | Doc | code.claude.com/docs/en/hooks | Referencia completa de hooks |
| 6 | Doc | code.claude.com/docs/en/memory | CLAUDE.md, auto memory, scoping |
| 7 | Doc | code.claude.com/docs/en/settings | Permissions, tool restrictions, env vars |
| 8 | Doc | code.claude.com/docs/en/plugins | Plugin hooks, CLAUDE_PLUGIN_ROOT |
| 9 | Blog | anthropic.com/engineering/claude-code-agent-skills | Degrees of freedom, plan-validate-execute |
| 10 | Blog | claude.com/blog/improving-skill-creator | Evals, benchmarks, trigger precision |
| 11 | Blog | anthropic.com/engineering/claude-code-best-practices | Workflow patterns, context management |
