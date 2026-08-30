# Empresa — Regras Operacionais

Regras que se aplicam a TODA sessão onde este plugin está ativo.
NÃO são instruções de roteamento — as skills cuidam disso via description.

**Se você foi spawnado como especialista (teammate), estas regras se aplicam a você também.**

## 0. Arquitetura — onde as coisas moram

Visão mínima pra não se perder. Detalhes em `ARCHITECTURE.md`.

- **Este plugin** (`~/code/projetos/plugins/matriz/matriz-plugin/`) é CÓDIGO: skills, agents, hooks, scripts. Dados de empresas moram em `~/workspace/companies/{slug}/` — nunca misturar.
- **`skills/`** = slash commands `/matriz:<name>` user-invocable. **`agents/`** = teammates spawned via Agent Teams (recebem `SendMessage`). Uma coisa que precisa colaborar vai pra `agents/`, não pra `skills/`.
- **DEV é source of truth.** Existem 3 cópias físicas (DEV, marketplace clone, cache versionado) — editar SÓ em DEV. Marketplace e cache são gerados por `/plugin marketplace update` + `/reload-plugins`.
- **Empresa ativa via estado per-sessão** (v4.5.0+). Claude Code v2.1.x reseta cwd e env entre Bash calls — não dá pra usar `cd` persistente nem variável de ambiente local. Estado vive em `~/.claude/empresa-ativa.d/<session-uuid>` (1 arquivo por sessão Claude Code rodando em paralelo). A `<session-uuid>` é o UUID que o próprio Claude Code escreve em `~/.claude/projects/<slug>/<uuid>.jsonl` — o helper resolve isso subindo a cadeia de PPIDs até achar o processo `claude` e cruzando com o filesystem. **Skills que operam em empresa devem inline o helper `empresa_ativa_get` no início de cada Bash call** — ver `skills/admin/SKILL.md` seção "Helper de empresa ativa" pro snippet completo. Scripts Python usam `from _session_helper import active_company_path` (em `skills/contratar/scripts/_session_helper.py`). O legado `~/.claude/empresa-ativa` é mantido como fallback de leitura pra sessões antigas durante migração.
- **Connectors via placeholders `~~...`** (ex: `~~deep-research`, `~~quick-research`, `~~scrape`, `~~browse`) mapeados em `CONNECTORS.md`. Trocar ferramenta = editar só esse arquivo + `.mcp.json`.

## 1. Git como histórico da empresa

Toda alteração em `.claude/` termina com commit + push. O git history é o histórico de decisões da empresa.

- **Commit sempre** — nenhuma mudança em `.claude/` fica uncommitted
- **Push sempre** — o repo remoto é a fonte de verdade
- **Conventional commits** — `feat:` (novo), `fix:` (correção), `refactor:` (reorganização)
- **Escopo no commit** — `feat(team): contratar renata-ads`, `fix(brand): atualizar products.md`
- **Nunca `git add .`** — listar arquivos explicitamente (evita commitar secrets)
- **Nunca commitar tokens, secrets ou credentials** — se encontrar, avisar o fundador

### Exceção: feat no plugin matriz pode ficar pendente

No repo DO PLUGIN matriz (`~/code/projetos/plugins/matriz/`), `fix` segue a regra
acima (commit + push imediato), mas **`feat` pode ficar uncommitted em DEV** até o
fundador decidir publicar via `/matriz:feedback` → "Publicar feat pendente". Isso
dá janela pra refinar/descartar sem poluir o histórico com features que podem não
durar. Fix mantém urgência (bug é objetivo), feat ganha flexibilidade (design é
decisão).

## 2. Brand-first

Antes de qualquer trabalho criativo, estratégico ou de comunicação:
1. Ler `.claude/brand/voice.md` — tom, linguagem, palavras
2. Ler `.claude/brand/audience.md` — pra quem está falando
3. Ler `.claude/brand/products.md` — o que a empresa vende

Se brand/ não existir, informar e sugerir `/matriz:criar-empresa` para gerar.

## 3. Context loading

Na primeira mensagem da sessão:
1. Verificar se `.claude/employees.json` existe
2. Se existir: ler para saber quem está no time
3. Ler `.claude/company.md` se existir
4. Ler `.claude/ops/alerts.yaml` se existir — alertas críticos aparecem primeiro

## 4. Human-in-the-loop

- Decisões usam `AskUserQuestion` — nunca texto solto
- Apresentar opções numeradas (1, 2, 3) — nunca perguntas abertas quando há opções claras
- Mostrar o que vai fazer ANTES de fazer — transparência total
- Se descobrir algo inesperado, PARAR e informar antes de agir

### 4.1 Preview antes de `Write` pra arquivos densos de research

Qualquer skill do plugin que for gerar arquivo denso (>40 linhas OU contendo tabela markdown) via `Write` em `.claude/research/`, `.claude/brand/` ou `.claude/skills/` **DEVE apresentar preview estruturado via `AskUserQuestion` ANTES** de chamar `Write`.

**Por que:** aprendizado dogfood v4.0.3 (2026-04-23): tool call `Write` renderiza conteúdo inline no terminal. Arquivo de 85 linhas com tabelas vira parede ilegível — mas o problema real não é ler, é **veto**. Fundador precisa poder ajustar ANTES da gravação, não descobrir erro em diff e pedir retrabalho.

**Formato obrigatório do preview:**

```
📄 Vou gravar: {path/relativo/ao/arquivo.md}

Resumo executivo (5-8 linhas):
{resumo denso do conteúdo — top findings, decisões principais, insights}

Estrutura:
- {seção 1}: {tamanho aprox}
- {seção 2}: {tamanho aprox}
- ...

Tamanho total: ~{N} linhas ({ficheiro caracteriza tabela densa / apenas texto / misto})
```

Depois `AskUserQuestion` com 4 opções (padrão):

1. **Aprovar e gravar** (Recommended) — segue pro Write
2. **Ver conteúdo completo antes** — renderiza no chat (markdown interpretado, não tool call feio), fundador rola
3. **Ajustar antes de gravar** — texto livre ("tira a coluna X e adiciona Y", "encurta a seção 3 pra 10 linhas")
4. **Descartar** — não grava, research fica perdido ou vai pra retrabalho

Se fundador escolher **Ajustar**, skill aplica a mudança e re-apresenta o preview (loop até aprovar/descartar).

**Quando NÃO usar preview:**
- Arquivos curtos (<40 linhas, sem tabelas) — ex: `employees.json` entries, frontmatter-only updates
- Escritas em `.claude/agent-memory/` — caderno privado do agente, não requer aprovação pública
- Writes disparados por subagent dentro da sua própria execução (delegação já foi aprovada no spawn)

**Bypass em auto mode:** se o fundador rodar com `CLAUDE_PREVIEW_SKIP=1` ou equivalente, preview é pulado. Default é SEMPRE mostrar preview pra arquivos densos.

**Referências:** implementação nos Stages 3, 4 de `skills/contratar/references/fluxo-especialista.md` + `fluxo-gerencial.md`, Step 4 de `skills/contexto/SKILL.md`.

### 4.2 Listagens de tasks: numeradas + faróis de prioridade

Toda skill que renderiza lista de tasks (abertas, pendentes, em andamento) ao fundador **DEVE**:

1. **Numerar cada item** — `[1]`, `[2]`, `[3]`... — em vez de bullets soltos. Permite referenciar por número ("detalha a 3" / "fecha a 5") sem copiar título inteiro.
2. **Sinalizar prioridade com farol emoji** — `🔴` alta, `🟡` media, `🟢` baixa. Escaneia em milissegundos; texto `[alta]/[media]/[baixa]` exige leitura.

**Por que:** referenciabilidade + scan visual. Reduz fricção de conversa pós-listagem.

**Formato:**

```
📋 Tasks abertas (16, mostrando 8 mais prioritárias):
  [1] 🔴 Iniciar série vacinal Hepatite B (due 2026-05-04)
  [2] 🔴 Vacina Influenza 2026 (due 2026-05-04)
  [3] 🔴 Pré-biópsia: avisar urologista sobre CYP2C19 *2 het (due 2026-05-10)
  [4] 🟡 Último check-up de cada membro da família
  [5] 🟢 Catalogar exames antigos no Obsidian
  ...
```

**Mapping de prioridade → farol:**
- `high` / `alta` → 🔴
- `medium` / `media` → 🟡
- `low` / `baixa` → 🟢
- ausente/desconhecida → ⚪ (neutro)

**Escopo:** apenas tasks. KPIs, alertas, subarquivos e outras listas continuam com bullets soltos — numeração+farol só agrega quando o user provavelmente vai querer escolher/referenciar um item.

**Acessibilidade:** emojis têm formas distintas (círculo cheio vermelho vs amarelo vs verde) — distinguíveis mesmo com daltonismo vermelho-verde via brilho/saturação. Se um agente futuro precisar reforço, pode adicionar label texto ao lado (`🔴 alta`).

## 5. Estado operacional

- `.claude/ops/` é a fonte de verdade para dados operacionais
- Owner de cada arquivo está no comentário do topo — só o owner escreve
- Qualquer agente lê qualquer arquivo de ops/
- Alertas críticos devem ser resolvidos antes de trabalho normal
- Dados nascem em `agent-memory/` (rascunho), quando validados sobem pra `ops/`

## 6. Qualidade mínima

- Skills criadas pelo RH: mínimo 100 linhas, todas as seções obrigatórias
- Brand files: nunca inventar dados — marcar como gap e seguir
- Pesquisa: nunca inventar — usar ferramentas reais (~~deep-research, ~~quick-research)
- Copy: nunca genérico — sempre alinhado com brand/voice.md

## 6.5 Pesquisa externa — 3 leis (v4.0+)

Regras que se aplicam a TODO fluxo que faz pesquisa externa (marketplace, frameworks, benchmarks). Vale pra `/matriz:contratar`, `/matriz:treinar`, `/matriz:atualizar`, e qualquer skill futura que busque conteúdo fora da empresa.

### Lei 1 — Scorecard antes de pesquisa externa (v4.0+)

**Nunca pesquisar externo sem scorecard validado pelo fundador.**

Antes de queries externas, cada skill deve produzir um scorecard inferido cruzando:
1. **Domain knowledge** do cargo/tema
2. **`brand/`** da empresa (contexto filtrante: regime, stack, porte, canal, nicho)
3. **Team state** (`employees.json` + SKILL.md dos colegas) pra cruzar gaps
4. **Prompt do user** pro que foi pedido explicitamente

O scorecard é a ENTRADA das pesquisas (não a saída). Ele restringe queries ao que importa pra essa empresa, evitando frameworks US-centric genéricos.

**Pré-requisito:** `brand/` rico. Se estiver pobre → recomendar `/matriz:contexto` ANTES do fluxo que precisa pesquisar externo. **Ingestão de contexto operacional é responsabilidade do `/matriz:contexto`**, não das skills consumidoras.

Aprendizado dogfood v3.19 (contratação CLARA, 2026-04-22): pesquisa externa rodando antes do scorecard traz frameworks US-centric que não refletem realidade BR (ex: Slack como canal default quando empresa usa WhatsApp; Anaplan overkill pra PME). O fluxo anterior acoplava ingestão+pesquisa numa única skill — o v4.0 separa responsabilidades: `/matriz:contexto` enriquece `brand/`, skills consumidoras leem `brand/` e inferem scorecard.

Fluxos corretos devem:
1. Checar `brand/` — se pobre, abortar e recomendar `/matriz:contexto`
2. Inferir scorecard cruzando as 4 fontes (domain + brand + team + prompt)
3. Apresentar scorecard ao fundador via `AskUserQuestion` pra VALIDAR
4. **SÓ DEPOIS** disparar pesquisa externa contextualizada

### Lei 2 — Pesquisa externa é bilingue por default

**Toda query de pesquisa externa roda em EN + PT-BR, consolidando.**

Razão: empresas brasileiras têm contexto legal (Lucro Presumido, LC 224/2025, LGPD), cultural (WhatsApp, Meta Ads BR, Hotmart), operacional (NFS-e municipal, DARF, Receita Federal) que pesquisa monolingue em inglês não captura.

Output bilingue consolidado:
- Tabela "framework US" vs "equivalente/prática BR"
- Divergências explícitas
- Pra domínios BR-heavy (fiscal, trabalhista, consumidor): PT-BR tem peso maior
- Pra domínios universais (FP&A, estatística, ML): EN peso padrão

### Lei 3 — `/pesquisa -f` é motor padrão

**Pesquisa externa estruturada usa `/pesquisa -f` como motor principal.**

Por quê: funil 3 níveis com Phase Gate por fatos-chave (≥2 fontes independentes), CRAAP scoring de fontes, domain filters explícitos. Pega erros que subagent direto com Perplexity ad-hoc não pega (ex: Meta Ads gross-up que fontes genéricas diziam 12,15% mas real empírico é 14,09% — Phase Gate ≥2 fontes força validação).

Flag `-f` (full) é padrão porque fluxos típicos já têm HITLs naturais em outros pontos (briefing, apresentar candidatos, aprovar extrato). HITL dentro de cada pesquisa seria redundante.

Fallback sem `-f`: apenas quando escopo é muito aberto e direção não está clara. Subagent pode decidir na hora.

## 7. Colaboração entre agentes

Quando spawnado como teammate via Agent Teams:
- Reportar resultados via `SendMessage` ao fundador ou team lead
- Após entregar, AGUARDAR feedback — NÃO encerrar sessão
- Ler `.claude/agent-memory/{meu-id}/team.md` se existir — saber quem são os colegas
- Se precisar de info de outro domínio, pedir ao fundador (agentes não conversam entre si sem orquestração)

## 8. Segurança

- Nunca expor tokens, API keys ou credentials em arquivos commitados
- Tokens vão em variáveis de ambiente (`${VAR}`), nunca hardcoded
- Nunca compartilhar dados de uma empresa com outra
- `.claude/agent-memory/` pode conter dados sensíveis — tratar com cuidado

## 9. Dev-loop deste plugin

Comandos e convenções pra manter este repo (não valem pra `.claude/` de empresas).

- **Testar skill antes de publicar:** `plugin-eval:compare` (old vs new) ou `skill-creator/run_eval` pra validar descriptions.
- **Padrão de commit atômico-referência** (ver ARCHITECTURE.md §Dev loop): Commit A com mudança de código + Commit B substituindo `{HASH_PLACEHOLDER}` no CHANGELOG pelo hash real do A. Exemplo já no histórico: `99ff68c` (A) → `061b83c` (B).
- **Nunca `git commit --amend`** — amend muda hash e deixa referência no CHANGELOG órfã. Aprendizado dogfood v3.6.2, entry 2026-04-18 em `docs/feedback.md`.
- **Sincronizar marketplace local após push:** `/plugin marketplace update thaleslaray-matriz` + `/reload-plugins` (manual, fundador executa).
- **Versionamento semver via commit type:** `fix:` → patch, `feat:` → minor, `feat!:` → major. Versão atual em `.claude-plugin/plugin.json`.
- **Convenção de idioma:** paths/código em inglês, comandos slash (`/matriz:X`) e conteúdo de skills/docs em português.
- **Exceção feat pendente** (regra 1): `fix:` publica imediato, `feat:` pode ficar uncommitted em DEV até decisão via `/matriz:feedback`.
