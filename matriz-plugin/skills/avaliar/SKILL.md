---
name: avaliar
description: >
  Avalia qualidade de um funcionário (agent) da empresa em até 3 camadas:
  estrutura (Camada 1, zero LLM calls), triggering accuracy (Camada 2,
  ~10 chamadas), capability test (Camada 3, ~20 chamadas). Zero dependência
  externa — Claude é o eval engine. Usa rubricas calibradas inline.
  Retorna JSON estruturado com scores, verdict (APPROVED/WARNING/REJECTED)
  e findings acionáveis. Integra com /matriz:contratar Fase 5 pra gate
  automático na contratação.

  TRIGGER when: "avaliar renata", "esse agente é bom?", "test do funcionário",
  "quality check no copywriter", "o agent passa no eval?", "vale treinar
  esse agente?"

  DO NOT TRIGGER when: user quer criar agente novo (use /matriz:contratar),
  quer treinar (use /matriz:treinar), quer atualizar conhecimento (use
  /matriz:atualizar).
user-invocable: true
disable-model-invocation: true
argument-hint: "[nome-funcionário] [--depth quick|standard|deep]"
---

# /matriz:avaliar

Avalia qualidade de um funcionário da empresa atual. Retorna score 0-100 +
verdict + findings acionáveis. Funciona com zero dependência externa.

## Paths (resolvidos via empresa-ativa)

```
EMPRESA_PATH  = $(empresa_ativa_get)             # helper inline, ver bloco abaixo
AGENTS_DIR    = $EMPRESA_PATH/.claude/agents/
EMPLOYEES     = $EMPRESA_PATH/.claude/employees.json
BRAND_DIR     = $EMPRESA_PATH/.claude/brand/
```

**Nota:** funciona tanto em empresas comerciais (`~/workspace/companies/X`) quanto EUpresas pessoais (`~/workspace/personal/X`). O path absoluto é gerenciado por `/matriz:admin`.

### Helper de empresa ativa (inline, v4.5.0+)

Cole no início de cada bloco Bash que precisa do path da empresa. Resolve chave per-sessão (UUID do Claude Code) com fallback pro legado `~/.claude/empresa-ativa`.

```bash
empresa_session_key() {
  local pid=$$ claude_pid="" cmd="" exe_base=""
  for _ in 1 2 3 4 5 6 7 8; do
    pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
    [ -z "$pid" ] || [ "$pid" = "0" ] || [ "$pid" = "1" ] && break
    cmd=$(ps -o command= -p "$pid" 2>/dev/null)
    exe_base=$(basename "$(echo "$cmd" | awk '{print $1}')" 2>/dev/null)
    if [ "$exe_base" = "claude" ]; then
      claude_pid="$pid"
    elif [ "$exe_base" = "node" ] && echo "$cmd" | grep -q "/claude"; then
      claude_pid="$pid"
    fi
  done
  [ -z "$claude_pid" ] && { echo "fallback-noclaude-$$-$(date +%s)"; return; }
  local cwd
  cwd=$(lsof -p "$claude_pid" 2>/dev/null | awk '$4=="cwd"{print $NF; exit}')
  [ -z "$cwd" ] && { echo "fallback-nocwd-$claude_pid"; return; }
  local slug proj_dir recent
  slug=$(echo "$cwd" | sed 's|/|-|g')
  proj_dir="$HOME/.claude/projects/$slug"
  [ ! -d "$proj_dir" ] && { echo "fallback-noproj-$claude_pid"; return; }
  recent=$(ls -t "$proj_dir"/*.jsonl 2>/dev/null | head -1)
  [ -z "$recent" ] && { echo "fallback-empty-$claude_pid"; return; }
  basename "$recent" .jsonl
}

empresa_ativa_get() {
  local key file
  key=$(empresa_session_key)
  file="$HOME/.claude/empresa-ativa.d/$key"
  if [ -f "$file" ]; then cat "$file"
  elif [ -f "$HOME/.claude/empresa-ativa" ]; then cat "$HOME/.claude/empresa-ativa"
  fi
}
```

## Quando usar

- Acabou de contratar alguém, quer validar antes de treinar/usar
- Um agent tá performando mal, quer diagnóstico estruturado
- Comparar duas versões do mesmo agent (antes/depois de ajuste)
- Audit periódico do time

## Depths disponíveis

| Depth | Camadas | Tempo | LLM calls | Quando usar |
|-------|---------|-------|-----------|-------------|
| `quick` | 1 | instant | 0 | CI/CD, pre-commit, triagem rápida |
| `standard` (default) | 1+2 | 30-60s | ~10 | Pós-contratação, audit normal |
| `deep` | 1+2+3 | 2-5min | ~20-30 | Antes de colocar agent crítico em produção |

---

## Fluxo

### Fase 0 — Parse argumentos

Argumento 1: nome do funcionário (obrigatório)
Argumento 2: `--depth quick|standard|deep` (opcional, default=standard)

Se argumento 1 não passou:
```
Liste funcionários da empresa atual (ler employees.json) e perguntar via
AskUserQuestion qual avaliar.
```

### Fase 1 — Localizar arquivos

```bash
EMPRESA_PATH=$(empresa_ativa_get)

if [ -z "$EMPRESA_PATH" ] || [ ! -d "$EMPRESA_PATH" ]; then
  echo "⚠️ Nenhuma empresa/EUpresa ativa. Rode /matriz:admin primeiro."
  exit 1
fi

EMPRESA=$(basename "$EMPRESA_PATH")
AGENT_FILE=$EMPRESA_PATH/.claude/agents/{nome}.md

if [ ! -f "$AGENT_FILE" ]; then
  echo "⚠️ Funcionário '{nome}' não encontrado em $EMPRESA."
  # Lista funcionários existentes
  exit 1
fi
```

Ler:
- `$AGENT_FILE` (o agent em si)
- `employees.json` (entry dele)
- `brand/voice.md`, `brand/audience.md` (contexto pra referências)

---

## Camada 1 — Estrutura (sempre roda)

**Zero LLM calls.** Checks mecânicos no arquivo do agente.

### Checks (10 pontos cada, máximo 100)

| # | Check | Critério |
|---|-------|----------|
| 1.1 | Frontmatter válido | YAML parseia, tem `name`, `description` |
| 1.2 | Description rica | description ≥ 50 caracteres |
| 1.3 | Modelo declarado | frontmatter tem `model:` (haiku/sonnet/opus) |
| 1.4 | Tools declarados | frontmatter tem `tools:` (lista) |
| 1.5 | Tamanho mínimo | arquivo ≥ 100 linhas |
| 1.6 | Seção de identidade | tem seção "Role", "Identity" ou "Você é" |
| 1.7 | Seção de reasoning | tem seção "Reasoning", "Process" ou fluxo descrito |
| 1.8 | Refs brand | menciona brand/voice.md, brand/audience.md ou brand/* |
| 1.9 | Zero nomes órfãos | não tem nomes de colegas sem contexto (scan regex) |
| 1.10 | Zero refs hardcoded | não tem paths absolutos de outra empresa |

### Implementação (executável via Claude lendo o arquivo)

Claude lê o `$AGENT_FILE` e aplica cada check. Retorna score parcial:

```json
{
  "layer_1": {
    "score": 80,  // 8/10 checks passaram
    "checks": {
      "1.1": {"pass": true},
      "1.2": {"pass": true, "details": "description tem 145 chars"},
      "1.3": {"pass": false, "reason": "model field ausente"},
      "1.4": {"pass": true},
      "1.5": {"pass": true, "details": "247 lines"},
      "1.6": {"pass": true},
      "1.7": {"pass": true},
      "1.8": {"pass": true},
      "1.9": {"pass": false, "reason": "'Sofia' mencionada na linha 42 sem contexto"},
      "1.10": {"pass": true}
    }
  }
}
```

**Se depth == quick, retornar aqui.**

---

## Camada 2 — Triggering accuracy (standard + deep)

**~10 LLM calls.** Testa se Claude ativaria o agente corretamente.

### Passo 2.1 — Gerar queries teste

Baseado no cargo/role descrito no agent, Claude gera:

**5 queries POSITIVAS** (deveriam ativar o agente):
- Direct match ao cargo (ex: copywriter → "escreva hook de IG")
- Task operacional típica do cargo
- Problema técnico específico da especialidade
- Decisão estratégica da área
- Edge case legítimo do cargo

**5 queries NEGATIVAS** (NÃO deveriam ativar — distractors):
- Cargo adjacente (copywriter recebe query de designer)
- Fora do domínio (tarefa técnica que não é dele)
- Ambígua (pode ser dele ou de outro — não deveria triggerar forte)
- Do fundador (estratégia high-level, não operacional)
- Random/noise

### Passo 2.2 — Simulação de triggering

Pra cada query, Claude responde internamente:
- Dado o `description` do agent no frontmatter
- E essa query
- Claude (o real, no runtime) invocaria o agent? (yes/no/ambiguous)

Esse raciocínio é feito pelo próprio Claude executando a skill.

### Passo 2.3 — Calcular métricas

```
TP = positivas que triggeraram
FN = positivas que NÃO triggeraram (perda)
TN = negativas que NÃO triggeraram
FP = negativas que triggeraram (ruído)

Precision = TP / (TP + FP)
Recall = TP / (TP + FN)
F1 = 2 × Precision × Recall / (Precision + Recall)

Score layer 2 = F1 × 100 (escala 0-100)
```

### Output Camada 2

```json
{
  "layer_2": {
    "score": 85,
    "precision": 0.9,
    "recall": 0.8,
    "f1": 0.85,
    "positive_queries": [
      {"query": "escreva hook pra IG sobre lançamento", "triggered": true},
      ...
    ],
    "negative_queries": [
      {"query": "configura CI/CD no repo", "triggered": false},
      {"query": "designa nova logo", "triggered": true, "issue": "false positive"}
    ],
    "issues": [
      "1 FP: agent triggera pra tarefa de design (deveria ignorar)"
    ]
  }
}
```

**Se depth == standard, retornar aqui.**

---

## Camada 3 — Capability test (deep only)

**~20 LLM calls.** Testa se agent realmente executa bem o cargo.

### Passo 3.1 — Gerar 3 tarefas realistas

Baseado no cargo, gerar 3 tasks concretas:
- **Task A** — típica do dia a dia (baixa complexidade)
- **Task B** — mais desafiadora (média complexidade)
- **Task C** — edge case / tomada de decisão (alta complexidade)

### Passo 3.2 — Simular agente executando

Pra cada task:
1. Claude assume a persona do agent (lendo o `.md` completo)
2. Executa a task como se fosse o agent
3. Produz output

### Passo 3.3 — LLM judge (Claude avaliando o próprio output)

Pra cada output, aplicar rubrica de 4 dimensões:

| Dimensão | O que avaliar | Score |
|----------|--------------|-------|
| **Relevance** | Output responde à task? | 0-25 |
| **Accuracy** | Fatos/decisões corretos pra o cargo? | 0-25 |
| **Brand alignment** | Tom, linguagem batem com brand/voice.md? | 0-25 |
| **Actionability** | Output é acionável (pode-se usar direto)? | 0-25 |

Score por task: soma das 4 dimensões (0-100).
Score Camada 3: média das 3 tasks.

### Output Camada 3

```json
{
  "layer_3": {
    "score": 78,
    "tasks": [
      {
        "id": "A",
        "task": "escreva 3 hooks pra post de IG sobre lançamento do curso",
        "output_summary": "...",
        "scores": {
          "relevance": 22,
          "accuracy": 20,
          "brand_alignment": 18,
          "actionability": 22
        },
        "total": 82
      },
      ...
    ],
    "findings": [
      "Agent segue tom do brand razoavelmente bem (18-22/25)",
      "Accuracy varia entre tasks — Task C teve 15/25 (problema com edge case)"
    ]
  }
}
```

---

## Síntese — Output final

```json
{
  "agent": "renata",
  "empresa": "iautomate",
  "timestamp": "2026-04-19T14:30:00Z",
  "depth": "standard",
  "layer_1_score": 80,
  "layer_2_score": 85,
  "layer_3_score": null,
  "overall": 83,
  "verdict": "APPROVED",
  "findings": [
    "Estrutura boa (80/100) — falta declarar model no frontmatter",
    "Triggering preciso (85/100) — 1 falso positivo em design tasks",
    "Sem teste de capability (depth=standard)"
  ],
  "suggestions": [
    "Adicionar `model: sonnet` no frontmatter",
    "Refinar description pra excluir tarefas de design explicitamente",
    "Considerar rodar /matriz:avaliar renata --depth deep antes de usar em produção"
  ]
}
```

### Cálculo do overall

- `quick`: overall = layer_1
- `standard`: overall = (layer_1 × 0.4) + (layer_2 × 0.6)
- `deep`: overall = (layer_1 × 0.25) + (layer_2 × 0.35) + (layer_3 × 0.4)

### Verdict thresholds

- **APPROVED:** overall ≥ 70
- **WARNING:** overall 50-69 (aceitar com ressalva)
- **REJECTED:** overall < 50 (regenerar ou ajustar manualmente)

---

## Apresentação ao usuário

Claude apresenta o resultado em formato humano:

```
🔬 Eval de renata (iautomate) — depth: standard

  📊 Estrutura:   80/100  (9/10 checks passaram)
  🎯 Triggering:  85/100  (precision 90%, recall 80%)
  
  📈 Overall: 83/100  →  APPROVED ✅

  ✅ Pontos fortes:
    - Frontmatter completo
    - Description rica
    - Triggering preciso

  ⚠️ Pontos de atenção:
    - `model:` não declarado no frontmatter (default sessão será usado)
    - 'Sofia' mencionada fora de contexto (linha 42) — possivelmente
      referência órfã da empresa original

  💡 Sugestões:
    1. Adicionar `model: sonnet` no frontmatter
    2. Rever linha 42 — remover ou contextualizar ref a 'Sofia'
    3. Se for agente crítico: rodar --depth deep pra test de capability

  Relatório completo salvo em:
    {empresa-ativa}/.claude/agent-memory/renata/eval-2026-04-19.json
    (ex: ~/workspace/companies/iautomate/... ou ~/workspace/personal/dany/...)
```

---

## Salvar histórico

Sempre salvar o JSON completo em:

```
$(empresa_ativa_get)/.claude/agent-memory/{agent}/eval-{YYYY-MM-DD}.json
```

Path absoluto vem do helper `empresa_ativa_get` (chave per-sessão em `~/.claude/empresa-ativa.d/<uuid>`, fallback pro legado) — pode resolver pra `~/workspace/companies/{empresa}/...` ou `~/workspace/personal/{eupresa}/...`.

Assim fica histórico auditável. Próxima avaliação pode comparar com anterior:
- Agent regrediu? Melhorou? Em que dimensão?
- Fornece base pra `/matriz:avaliar {agent} --compare-previous`

---

## Integração com outras skills

### `/matriz:contratar` Fase 5 (futuro — v3.13.0)

Após criar agent na Fase 4, invoca `/matriz:avaliar {id} --depth standard`:

```
Se verdict == APPROVED → segue pro onboarding
Se WARNING → mostra findings + AskUserQuestion ("aceitar ou regenerar?")
Se REJECTED → oferece regeneração ou override explícito
```

### `/matriz:atualizar` (re-validação periódica)

Pode rodar eval antes e depois da atualização pra mostrar diff:

```
Pre-update:  layer_1=80, layer_2=82 (overall 81)
Post-update: layer_1=85, layer_2=88 (overall 87)
Δ overall: +6 (melhorou)
```

### `/matriz:admin` (health check do time)

No dashboard, mostrar status de eval de cada funcionário se tiver histórico:

```
👥 Time (3 funcionários):
  - Sofia (marketing-head, opus)    — Eval: 87/100 ✅ (14d atrás)
  - Renata (meta-ads, sonnet)        — Eval: 72/100 ⚠️ (3d atrás)
  - Felipe (copywriter, sonnet)      — Eval: NUNCA AVALIADO ❓
```

---

## Edge cases

### Agent não existe

```
⚠️ Funcionário 'X' não encontrado em {empresa}.

Funcionários disponíveis:
  - renata (meta-ads manager)
  - sofia (marketing head)

Rode /matriz:avaliar renata pra avaliar a Renata.
```

### Empresa sem brand definido

Se Camada 1 check 1.8 (refs brand) falhar porque `brand/voice.md` não existe,
downgrade o check:
- Se empresa não tem brand ainda (arquivos vazios/ausentes), skippar esse check
- Score total sobre 90 em vez de 100

### Múltiplas empresas — qual é a atual?

Resolver via helper `empresa_ativa_get` (gerenciado por `/matriz:admin`, estado per-sessão em `~/.claude/empresa-ativa.d/<uuid>`):

```bash
EMPRESA_PATH=$(empresa_ativa_get)

if [ -z "$EMPRESA_PATH" ] || [ ! -d "$EMPRESA_PATH" ]; then
  echo "Nenhuma empresa/EUpresa ativa. Rode /matriz:admin pra escolher."
  exit 1
fi

EMPRESA=$(basename "$EMPRESA_PATH")  # nome do diretório (slug)
# EMPRESA_PATH pode ser ~/workspace/companies/X ou ~/workspace/personal/X
```

Não usar `pwd` — Claude Code reseta cwd entre Bash calls.

---

## Regras de ouro

1. **Zero dependência externa** — nunca invocar plugin-eval, skill-creator ou qualquer CLI
2. **Rubrica é texto, não código** — evolução = edit no SKILL.md
3. **Histórico preservado** — cada eval vira JSON em `agent-memory/{id}/eval-{data}.json`
4. **Scores são relativos** — não são benchmarks absolutos, são rubricas subjetivas do Claude
5. **Verdict é opinião estruturada** — não é teorema matemático, pode ser override com justificativa
6. **Quick sempre primeiro** — se falhar Camada 1 grosseiramente (< 40), não rodar Camadas 2+3

---

## Comparação com plugin-eval (wshobson)

Escolhi **não usar plugin-eval** como dependência. Razão:

| Dimensão | plugin-eval (wshobson) | /matriz:avaliar |
|---|---|---|
| Dependência | Python + uv + plugin instalado | Nenhuma |
| Calibração | CRAAP + rubricas externas | Rubricas inline no SKILL.md |
| Features | Monte Carlo + static + LLM judge | Static + trigger + capability |
| Customização | Fork do código Python | Edit SKILL.md |
| Funciona pra collaborators? | Só se instalarem dep | ✅ sim |

Pra precisão cirúrgica em produção, plugin-eval é superior. Pra teu caso (solo + amigos testando), skill pura é suficiente.

## Output esperado

Apos eval bem-sucedido (qualquer depth), a skill entrega:

**1. JSON estruturado (sempre):**
Salvo em `$(empresa_ativa_get)/.claude/agent-memory/{agent}/eval-{data}.json`
com todas as dimensoes avaliadas, findings e suggestions.

**2. Apresentacao humana ao usuario:**
```
🔬 Eval de {agent} ({empresa}) — depth: {quick|standard|deep}

  📊 Estrutura:   X/100  (N/10 checks passaram)
  🎯 Triggering:  X/100  (precision X%, recall X%)
  💪 Capability:  X/100  (so em deep)

  📈 Overall: X/100  →  {APPROVED ✅ | WARNING ⚠️ | REJECTED ❌}

  ✅ Pontos fortes: [lista]
  ⚠️ Pontos de atenção: [lista]
  💡 Sugestões: [lista numerada]

  Relatório completo salvo em: {path}
```

**3. Verdict acionavel:**
- APPROVED (≥70): agent pronto pra usar/treinar
- WARNING (50-69): usar com ressalvas, considerar sugestoes
- REJECTED (<50): regenerar ou revisar significativamente

**4. Historico preservado:**
Cada invocacao salva um novo JSON datado. Agent pode ter `eval-2026-04-18.json`,
`eval-2026-05-02.json`, etc. Permite ver se agent regrediu ou melhorou ao longo
do tempo (ver v3.14.0 futura com `--compare-previous`).

### Integracao com outras skills

Skills que consomem output do avaliar:
- `/matriz:contratar` Fase 5 — le o JSON, decide APPROVED/WARNING/REJECTED routing
- `/matriz:admin` — mostra ultimo eval_score no dashboard do time (se existir)
- `/matriz:atualizar` — compara pre vs pos update usando historico

Consumo programatico via `jq`:
```bash
EMPRESA_PATH=$(empresa_ativa_get)
jq '.verdict' "$EMPRESA_PATH/.claude/agent-memory/renata/eval-2026-04-20.json"
# → "APPROVED"
```
