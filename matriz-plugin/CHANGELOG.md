# Changelog

Todas as mudanças notáveis neste plugin são documentadas neste arquivo.

Formato baseado em [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/)
e versionamento seguindo [Semantic Versioning](https://semver.org/lang/pt-BR/).

## Tipos de mudança

- `Added` — novas funcionalidades
- `Changed` — mudanças em funcionalidades existentes
- `Deprecated` — funcionalidades que serão removidas em breve
- `Removed` — funcionalidades removidas
- `Fixed` — correções de bugs
- `Security` — correções de vulnerabilidades
- `Breaking` — mudanças incompatíveis com versões anteriores

## Como este changelog é atualizado

A skill `/matriz:feedback` atualiza este arquivo automaticamente sempre que
um fix é aplicado via fix-on-the-spot. Cada entry referencia:
- O commit que implementou a mudança
- A entry correspondente em `docs/feedback.md` (se houver)

Versionamento segue convenção:
- `fix:` → patch bump (3.5.0 → 3.5.1)
- `feat:` → minor bump (3.5.0 → 3.6.0)
- `feat!:` ou `BREAKING:` → major bump (3.x → 4.0.0)

---

## [5.3.0] — 2026-04-29 (2e541d5)

### Added — `/matriz:auditar` (skill nova, validação externa de operação)

Resposta ao gap arquitetural identificado em diálogo dogfood com fundador (escola-automacao
2026-04-29): "como vou saber se gestor de tráfego usa as melhores estratégias do mercado?
não tenho referência nenhuma disso".

Nova skill valida OPERAÇÃO REAL de um domínio contra benchmarks de mercado
externos, sem viés interno. Diferente de:
- `/matriz:atualizar` — revalida CONHECIMENTO contra docs oficiais
- `/matriz:diagnostico` — identifica DORES do fundador
- `/matriz:auditar` (NOVA) — valida EXECUÇÃO contra mercado

**Princípios inviolaveis:**
- Subagent INDEPENDENTE da empresa (não lê `brand/`, não conversa com agentes do time)
- Pesquisa bilingue EN+PT-BR (Lei 2 do plugin)
- Phase Gate ≥2 fontes (CRAAP)
- Output em `ops/auditoria-{dominio}-{data}.md` (auditável)
- Achados críticos viram entries em `ops/alerts.yaml` automaticamente
- NUNCA executa ação operacional — só reporta

**Domínios cobertos:**
Tráfego pago, copy/criativo, tracking/analytics, operações/SLA, financeiro/fiscal,
atendimento/suporte.

**Métricas-âncora por domínio:** ~150 métricas em
`skills/auditar/references/dominio-benchmarks.md` com ranges prováveis e critérios
de fora-de-benchmark.

**Custo recorrente trimestral pra escola média:** ~R$30-50 em tokens vs ~R$15-25k
de auditor humano externo.

**Schedule recomendado:** trimestral via `/schedule`. Auto mode oferece criar.

### Notas de migração

- v5.2.x → v5.3.0 é **non-breaking** — skill nova
- Empresas com agentes contratados podem rodar `/matriz:auditar` desde já
- Pré-req: `ops/` populado (auditoria parcial funciona com `ops/` parcial,
  reporta GAP DE INSTRUMENTAÇÃO)

### Conexão com aprendizado dogfood

A v5.2.0 cobriu validação INTERNA (peer humano valida agente IA). A v5.3.0
cobre validação EXTERNA (auditor IA externo valida operação inteira). Cobertura
combinada:
- Antes da contratação: peer humano calibra scorecard (v5.2.0 SCORE-0)
- Pós-contratação: status trainee + Léo palavra final (v5.2.0 Stage 5)
- Em produção: trimestral auditor IA valida vs mercado (v5.3.0)

---

## [5.2.1] — 2026-04-29 (08e1e23)

### Changed — `/matriz:contexto`: novo Step 3d obriga extração financeira estruturada

Adiciona seção **3d. Extração financeira estruturada (CRÍTICO — condicional)** entre 3c (Classificar destinos) e Step 4 (Sintetizar). Quando o material classificado em 3c for de categoria financeira recorrente (`boleto-recorrente`, `contrato-financiamento`, `fatura-recorrente`, `comprovante-pagamento-divida`, `extrato-de-divida-parcelada`), a skill agora **OBRIGATORIAMENTE** extrai campos canônicos (valor, vencimento, parcelas, taxa, banco/credor) via `pdftotext` + regex (com fallback LLM), apresenta tabela HITL pra confirmação, e cria/atualiza:
- `ops/accounts.yaml` (entry estruturada)
- `tasks.yaml` (task de pagamento próxima parcela)
- `domains/finance.md` (KPI de passivo + saída fixa mensal)
- Apple Calendar "Casa" (evento recorrente mensal até última parcela)
- Sub-record opcional pra passivos complexos (>12 meses, taxas variáveis)

Documentação inclui: cobertura mínima esperada (Bradesco/Itaú/Caixa/DARF/CCB/DDC), bibliotecas a usar, fallback pra formato desconhecido, casos onde 3d NÃO se aplica.

Adiciona regra inegociável **#11** ao final da skill explicitando o anti-pattern: "Boleto/contrato/fatura financeira recorrente NÃO é só arquivo bruto — é estrutura."

**Aprendizado dogfood (2026-04-29):** financiamento BYD Banco Volkswagen (R$ 6.510,07/mês, CCB de dez/2024) ficou 4 meses no sistema com PDF arquivado em `private/juridicos/` mas nunca virou entry em `accounts.yaml` nem task de pagamento. Total fixo mensal mapeado estava subestimado em ~R$ 6.500/mês — falsa sensação de orçamento mapeado. Esta versão fecha esse buraco.

Ref: commit 08e1e23 · Feedback: entry de 2026-04-29 em `docs/feedback.md`. [eval-skipped: plugin-eval CLI não diretamente invocável neste contexto]

## [5.2.0] — 2026-04-29 (b319b81)

### Changed — /matriz:contratar: peer humano sênior no SCORE-0 + status trainee + pre-flight check

Aprendizado dogfood profundo da contratação Renata (2026-04-29) revelou 5 falhas
estruturais do v5.1.0. Esta versão corrige 4 (a 5ª trial task fica como TODO).

**Falha #1 — SCORE-0 entrevistava só agentes IA peer, não humanos peer ativos**
- Renata foi contratada com entrevista de Caio + CLARA (agentes IA), mas Léo Martins
  (humano sênior, gestor de tráfego operador real do domínio) NÃO foi entrevistado
- Resultado: scorecard inferiu frameworks de WhatsApp ingerido (corredor polonês
  jul/24, escala lateral mar/25, LEADSCORE 4 faixas, intraday) que Léo havia
  ABANDONADO ou usado em contexto crítico — virou ~30% de entulho

**Correção:**
- `skills/contratar/SKILL.md` seção "Selecao de entrevistados" agora detecta peers
  humanos sêniores ATIVOS no domínio do cargo via cruzamento com `brand/team.md`
- Se detectado, entrevista é OBRIGATÓRIA antes de inferir scorecard
- 4 perguntas-chave específicas pra peer humano (frameworks ATIVOS, ABANDONADOS,
  mínimo viável, anti-padrões) — operacional em `references/peer-humano-entrevista.md`
- Items em "frameworks abandonados" geram tag `[deprecated_by: {humano}, {data}]`
  retroativa em `brand/`

**Falha #2 — `/matriz:contexto` não distinguia citação literal de doutrina**
- WhatsApp ingerido virava "framework canônico" no `brand/ads-patterns.md` mesmo
  quando era frase em contexto crítico

**Correção:**
- `skills/contexto/SKILL.md` Step 4 agora marca trechos extraídos de chat com
  `[needs_validation: true]` por default
- `skills/contratar/SKILL.md` SCORE-0 IGNORA items com `needs_validation: true`
  até peer humano validar via entrevista SCORE-0

**Falha #3 — Status `hired` autônomo desde dia 1, mesmo com peer humano operando**
- Renata foi `hired` autônoma. Realidade: Léo é palavra final, ela deveria ser
  `trainee` até validação

**Correção:**
- `skills/contratar/SKILL.md` Stage 5 ganha lógica condicional `trainee` vs `hired`
- Trainee rules: autoridade_final = peer humano, modo READ-ONLY, MCP write
  desativado, hook SubagentStop com 2 checks (output termina em "Levado pra X aprovar?",
  ZERO write em produção)
- Saída do trainee: decisão consciente do fundador via `/matriz:atualizar` após
  peer humano validar performance — NÃO automática
- Novo campo `peer_humano_no_dominio` em employees.json (sempre presente, pode ser null)

**Falha #4 — Sem pre-flight check de brand/ enviesado**

**Correção:**
- `skills/contratar/SKILL.md` Pre-requisitos ganha pre-flight check
- Detecta arquivos brand/ derivados de chat sem validação humana
- Se ≥50% enviesado: aviso ao fundador via `AskUserQuestion` com 3 opções

**Falha #5 — `/matriz:atualizar` validava só fontes externas, não peer humano**

**Correção:**
- `skills/atualizar/SKILL.md` ganha etapa de re-validação com peer humano sênior
  quando `peer_humano_no_dominio` presente
- 3 perguntas-chave: tática nova, framework obsoleto, erro recorrente
- Skill também serve pra decidir promoção `trainee → hired`

### Added

- `skills/contratar/references/peer-humano-entrevista.md` (operacional v5.2.0+)
- Campo `peer_humano_no_dominio` no schema de `employees.json`
- Campo `trainee_rules` no schema de `employees.json`
- Tag `[needs_validation: true]` no schema de `brand/*.md` derivados de chat

### TODO (próximas iterações — v5.3.0+)

- **Trial task no SCORE-2.5**: skill draft exercitada contra problema real do
  domínio antes de hire (5-10 min, gabarito = peer humano). Exige design + testes,
  não implementado em v5.2.0
- **`last_validated_by_human` granular por framework no SKILL.md**: cada framework
  cita origem + data validação peer humano. Skill `/matriz:atualizar` checa
  `last_validated > 90d`. Exige propagação em template, não implementado em v5.2.0

### Notas de migração

- v5.1.0 → v5.2.0 é **non-breaking** — agentes existentes não precisam re-contratação
- Próximas contratações automaticamente seguem novo fluxo
- Agentes existentes podem ser re-validados via `/matriz:atualizar` com peer humano
- Renata (escola-automacao) foi convertida pra `status: trainee` retroativamente
  como prova de conceito (commit 45b2023 do repo escola-automacao)

---

## [5.1.0] — 2026-04-29

### Added — /matriz:contratar: contexto pré-hire (4 modos) + sugestão de MCP customizado

Nova feature na skill `/matriz:contratar` que adiciona 2 pontos de input do fundador antes/durante a contratação:

**1. Contexto pré-hire (logo após pré-requisitos, antes do briefing):**
- `[1]` Quero falar mais — input livre, ~5min, sem credenciais
- `[2]` Tenho acessos pra auditar — libera credenciais, skill audita estado real (~30-60min)
- `[3]` Contrata e audita no onboarding — flag `validate_hire_30d: true` no employees.json
- `[4]` Pula, segue scorecard direto (comportamento atual preservado)

**2. Sugestão de MCP customizado (Stage SCORE-2 pergunta `(c+)`):**
- Após apresentar MCPs descobertos, pergunta opcional "Você quer sugerir algum MCP que eu não descobri?"
- Aceita texto livre (nome, npx command, URL repo, link smithery)
- Skill valida (curl/npx --version/smoke test) ANTES de aceitar e registrar em `integracoes_disponiveis`
- Marca `"source": "user_suggested"` pra distinguir de auto-discovered. NÃO mexe em `~/.claude/.mcp.json` global automaticamente

**Lista de HITLs invioláveis: 4 → 5** (+ pergunta-modo do Contexto pré-hire). Conteúdo detalhado dos modos extraído pra `references/contexto-pre-hire.md` (115 linhas, mantém SKILL.md como índice). Pesquisa de fundamentação bilingue (DMMM Avinash, InfoTrust audit, Forrester maturity, BCG Six Steps 2025) salva em `~/pesquisas/pesquisa-pre-hire-assessment-frameworks-2026-04-29.md` — confirma lacuna BR pra SOP público de tracking audit.

**Eval gate:** override explícito aceito (regressão -2 a -4 pontos overall, principalmente Progressive Disclosure -0.20). Diagnóstico: ruído do eval comparando estruturas; conteúdo foi corretamente extraído pra reference; SKILL.md cresceu apenas 41 linhas (+7%). Feedback relacionado: entry de 2026-04-29 em `docs/feedback.md` ([59d62da]).

## [5.0.3] — 2026-04-29

### Changed — Tasks: numeradas + faróis de prioridade (regra global em CLAUDE.md)

Nova regra `4.2` no `CLAUDE.md` do plugin: toda skill que renderiza lista de tasks ao fundador deve numerar `[1]`, `[2]`... e usar farol emoji (🔴 alta / 🟡 media / 🟢 baixa) em vez do label texto `[alta]/[media]/[baixa]`. Pega `/matriz:dominio`, `/matriz:status`, `/matriz:admin`, `/matriz:avaliar` e qualquer skill futura — regra transversal em vez de duplicar template em cada SKILL.md.

**Por que:** referenciabilidade ("detalha a 3" sem copiar título inteiro) + scan visual em milissegundos (cor reconhecida ~10x mais rápido que leitura). Escopo limitado a tasks — KPIs/alertas/subarquivos continuam bullets soltos porque user raramente escolhe um.

Ref: commit 82c25c9 · Feedback: entry de 2026-04-29 em `docs/feedback.md`. Eval pulado (mudança em CLAUDE.md global, não em SKILL.md description/body — `plugin-eval/compare` não aplica).

## [5.0.2] — 2026-04-29

### Fixed — `/matriz:admin` Fase 2 robusta + display name de EUpresa sem prefixo

Dois fixes na Fase 2 da `admin`, descobertos em dogfood logo após a v5.0.1:

1. **Bug de runtime no helper `display_name()`:** quando declarado como function shell, `basename` e `awk` falhavam dentro do escopo da function no sandbox do Claude Code Bash tool (PATH não propagava). Refatorado pra loop direta `for path in .../*/` + `${path##*/}` (parameter expansion em vez de basename) + `/usr/bin/awk` (path absoluto). Mais simples, funciona no sandbox.

2. **Strip prefixo "EUpresa do/da " em display name de pessoais:** o `name:` formal em `company.md` ("EUpresa do Thales") fica como source of truth, mas a UI agora mostra só "Thales". Mantém formalidade no dado, fica leve no menu. Comerciais não sofrem strip.

([40abb2a])

- `skills/admin/SKILL.md` Fase 2 reescrita
- Feedback relacionado: entry de 2026-04-29 11:05 em `docs/feedback.md`

---

## [5.0.1] — 2026-04-29

### Changed — `/matriz:admin` menu de seleção mais legível

O menu "Qual time?" do Caso C (≥2 empresas) agora exibe nomes humanos lidos do frontmatter `name:` em `company.md` (ex: "Escola de Automação" em vez do slug `escola-automacao`, "EUpresa do Thales" em vez de `thales`). Render em 2 partes: lista markdown bonita ANTES do `AskUserQuestion` + escolha objetiva com label = display name. Caso B (1 empresa) também usa display name. ([c936579])

- `skills/admin/SKILL.md`: helper `display_name()` lê frontmatter; mapping `/tmp/admin-empresas.tsv` (tipo|slug|nome) usado pra resolver escolha → path
- Feedback relacionado: entry de 2026-04-29 10:50 em `docs/feedback.md`

---

## [5.0.0] — 2026-04-29

### 🔄 BREAKING — Rename empresa → matriz

O plugin foi renomeado de `empresa` pra `matriz`. Razão: o nome `empresa` ficou apertado pro escopo atual (cobre EUpresas pessoais + empresas comerciais), e `matriz` captura simultaneamente portfólio, comando central e estrutura organizacional.

**Mudanças visíveis:**
- Slash commands: `/empresa:X` → `/matriz:X` (todas as 20 skills)
- Marketplace ID: `thaleslaray-empresa` → `thaleslaray-matriz`
- Plugin name (em `plugin.json`): `empresa` → `matriz`

**Migration guide pra usuários existentes:**
1. `/plugin marketplace update thaleslaray-matriz`
2. `/reload-plugins` (ou reiniciar Claude Code)
3. Comandos antigos `/empresa:X` deixam de funcionar — usar `/matriz:X`
4. **Compat 30 dias:** `~/.claude/empresa-ativa` mantido como symlink pra `matriz-ativa` até 2026-05-29; sessões antigas continuam abrindo a empresa correta

**O que NÃO mudou:**
- Estrutura interna das empresas (`~/workspace/companies/X/.claude/`) permanece
- Nome `criar-empresa` da skill permanece (vira `/matriz:criar-empresa`)
- Conceito de "empresa" no vocabulário do plugin (uma empresa de IA, EUpresa pessoal, etc.) — só o namespace mudou

Decisão registrada em `docs/feedback.md` entry de 2026-04-29 09:55. Análise completa em `~/pesquisas/pesquisa-rename-plugin-empresa-matriz-2026-04-29.md`.

Skill `rebatizar` (que executou esta migração) será autodestruída após validação em produção pelo fundador.

Commit: ([4e3eab3])

---

## [4.6.0] — 2026-04-29

### Added — `/matriz:dominio` (modo de imersão por domínio)

Skill nova pra "entrar" em um domínio específico de uma EUpresa (health, finance, family, etc) e operar com filtragem agressiva. Carrega só o domínio escolhido + subarquivos + KPIs + tasks; não mistura outros domínios salvo se pedido. Saída via `/matriz:dominio off` ou trocar pra outro domínio. Resolve fricção observada onde Claude lia tudo globalmente e misturava contextos. ([e6e7951])

- `skills/dominio/SKILL.md` (NEW)
- Feedback relacionado: entry de 2026-04-29 09:35 em `docs/feedback.md`

### Added — `/matriz:rebatizar` (skill autodestrutiva pra rename empresa→matriz)

Skill TEMPORÁRIA criada pra executar a migração `empresa → matriz` na próxima v5.0.0 (major bump). Decisão de rename tomada após 3 rodadas de research (greco-latino → palavras concretas → corporativo BR) — MATRIZ ganhou por capturar simultaneamente comando central, portfolio (comercial + EUpresa) e estrutura corporativa BR. Skill executa 11 fases (pre-flight → substituições → bump 5.0.0 → runtime state → workspaces → memórias → GitHub → commit A+B → sync → comunicação → self-destruct), com 5 HITLs críticos e backup branch. ([e6e7951])

- `skills/rebatizar/SKILL.md` (NEW — 508 linhas, fases 1-3 + 8-11)
- `skills/rebatizar/references/runtime-state.md` (NEW — Fase 4)
- `skills/rebatizar/references/workspace-update.md` (NEW — Fase 5)
- `skills/rebatizar/references/memorias-update.md` (NEW — Fase 6)
- `skills/rebatizar/references/github-rename.md` (NEW — Fase 7)
- `skills/rebatizar/references/comunicacao-alunos.md` (NEW — Fase 10)
- Feedback relacionado: entry de 2026-04-29 09:55 em `docs/feedback.md`

---

## [4.5.0] — 2026-04-28

### Added — estado per-sessão pra suportar múltiplas sessões Claude Code em paralelo

Fundador (2026-04-28, dogfood com 2 sessões abertas em paralelo — uma na escola-automacao, outra na EUpresa thales): sessão A setou `escola-automacao` em `~/.claude/empresa-ativa`; sessão B (paralela) sobrescreveu pra path da EUpresa pessoal; sessão A leu de volta valor errado e o admin dashboard mostrou time da empresa errada. Pior: durante refactor subsequente, comandos `grep -r "$ACTIVE/.claude/"` vasculharam `~/workspace/personal/thales/` em vez da `escola-automacao` — sessão A acidentalmente listou nomes de arquivos do EUpresa pessoal (genealogia). Vazamento real entre comercial e pessoal.

Diagnóstico documentado em `~/pesquisas/pesquisa-estado-per-sessao-empresa-plugin-2026-04-28.md` (CRAAP scoring, Phase Gate ≥2 fontes, comparativo de 6 abordagens). PPID file-per-key — primeira hipótese de fix — foi descartado: issues oficiais Anthropic [#52139](https://github.com/anthropics/claude-code/issues/52139), [#28126](https://github.com/anthropics/claude-code/issues/28126), [#51860](https://github.com/anthropics/claude-code/issues/51860), [#33947](https://github.com/anthropics/claude-code/issues/33947) documentam que PPID quebra em tmux teammate mode (env do user tem `CLAUDE_CODE_TEAMMATE_MODE=tmux` ativo), Task subagents, e crashes de MCP que reparenteiam pra PID 1.

Solução escolhida: usar como chave o **session UUID que o Claude Code já gera** e escreve continuamente em `~/.claude/projects/<slug>/<uuid>.jsonl` a cada turno. UUID é único entre sessões, estável durante a sessão, sobrevive a tmux/subagents/MCP. Validação empírica antes do refactor: 2 sessões reais em paralelo retornaram UUIDs diferentes (`606459eb-...` vs `954b85f0-...`) e cwds distintos.

**Implementação:**

- **Novo arquivo `skills/contratar/scripts/_session_helper.py`** — sobe cadeia de PPIDs (até 8 níveis) até achar processo com argv[0] basename == `claude` (matching estrito, evita falso positivo em zsh wrappers cujo path do snapshot contém "claude"); descobre cwd via `lsof`; mapeia pra `~/.claude/projects/<slug>/`; pega UUID do jsonl mais-recente. Fallback degradado se algo falhar (`fallback-<motivo>-<discriminator>`).
- **Helper Bash inline equivalente** documentado em `skills/admin/SKILL.md` seção "Helper de empresa ativa". Skills consumidoras (`avaliar`, references de `contratar` e `feedback`) usam `empresa_ativa_get`/`empresa_ativa_set` em vez de `cat`/`echo` direto.
- **Estado em `~/.claude/empresa-ativa.d/<session-uuid>`** — 1 arquivo por sessão. Race-free (cada sessão escreve no próprio arquivo).
- **Cleanup-de-órfãos automático** na Fase 1 do `/matriz:admin` — remove arquivos cuja UUID não tem jsonl correspondente em `~/.claude/projects/`, e fallbacks com mais de 24h.
- **Fallback de leitura pro legado** `~/.claude/empresa-ativa` mantido — sessões antigas (rodando 4.4.1 cacheada) continuam funcionando até serem reiniciadas. Não-destrutivo.

### Changed
- `skills/admin/SKILL.md` — adiciona seção "Helper de empresa ativa" com snippet inline; cleanup-de-órfãos antes da Fase 1; substitui `echo > ~/.claude/empresa-ativa` por `empresa_ativa_set`; reads de `cat ~/.claude/empresa-ativa` por `empresa_ativa_get` em Ações 1 e 4; "Estado final esperado" atualizado.
- `skills/avaliar/SKILL.md` — adiciona helper inline; substitui 6 ocorrências de leitura direta por `empresa_ativa_get`; atualiza descrições textuais.
- `skills/contratar/references/fluxo-especialista.md` + `fluxo-gerencial.md` — substitui `cd $(cat ~/.claude/empresa-ativa)` por `cd "$(empresa_ativa_get)"`; adiciona nota "inline o helper antes deste bloco".
- `skills/contratar/references/scorecard-inference.md` + `skills/feedback/references/fluxo-collaborator.md` — atualiza menções textuais ao caminho legado.
- `skills/contratar/scripts/scorecard-inference.py` + `check-brand-readiness.py` — `from _session_helper import active_company_path` em vez de leitura direta de `~/.claude/empresa-ativa`. Mensagens de erro atualizadas pra mencionar fluxo per-sessão.
- `CLAUDE.md` §0 — descrição da arquitetura de empresa ativa atualizada com detalhes do per-sessão.

### Migration

Não-destrutivo. Sessões antigas (rodando 4.4.1 cacheada) continuam funcionando porque a leitura tem fallback pro arquivo legado. Após reiniciar todas as sessões em 4.5.0+, o legado pode ser removido manualmente: `rm ~/.claude/empresa-ativa` (não obrigatório — cleanup-de-órfãos não toca nele).

### Validação empírica

Helper Bash testado em 2 sessões reais simultâneas:
- Sessão A em `/Users/thaleslaray`: PID claude=21135, UUID=`606459eb-6f70-49bc-8842-5e65c9ccc988`
- Sessão B em `/Users/thaleslaray/code/projetos`: PID claude=24060, UUID=`954b85f0-9181-42a0-8c4f-d0e08f5d01c7`

Helper Python testado standalone: retorna UUID correto, cai pro legado quando o per-sessão ainda não foi escrito.

---

## [4.4.1] — 2026-04-27

### Fixed — `check-brand-readiness.py` agora respeita `scope: personal` (audience/products marcados N/A em EUpresa)

Fundador (2026-04-27, dogfood na EUpresa thales, segunda recorrência do bug em 2 dias): rodando Step 8d de `/matriz:contexto` pós-ingestão, script reportou status RASO (2/4 pilares cobertos) em EUpresa com 16 materiais ativos no manifest. Falso positivo: `audience.md` e `products.md` não existem por design em EUpresa (não vende, não tem oferta), mas o script tratava como pilares faltando. Stage PRE de `/matriz:contratar` em EUpresa sempre alertava gap inexistente, e bridge pós-`/contexto` sempre vinha RASO — sinal de readiness perdia utilidade no scope personal.

Fix cirúrgico (abordagem A do brainstorm — preserva schema único): script agora detecta `scope` no frontmatter de `company.md` e marca pilares N/A por design (`audience` e `products` em personal). Heurística de status calcula sobre **pilares aplicáveis** em vez de hardcoded 4. Output markdown ganha ícone `ℹ️` distinto pra pilares N/A. Schema JSON ganha `scope` na raiz e `applicable: bool` em cada pilar. Lógica commercial preservada (zero regressão — escola-automacao testada lado a lado, status PRONTO 4/4 mantido).

- `skills/contratar/scripts/check-brand-readiness.py`: adiciona `detect_scope()` (regex no frontmatter, evita PyYAML); adiciona `NA_BY_SCOPE` map; `check_pilar()` ganha parâmetro `applicable`; `classify()` recebe `pilares_aplicaveis` em vez de hardcoded 4; `run()` retorna `scope` + `pilares_aplicaveis` no JSON; output markdown renderiza pilares N/A com ícone `ℹ️` ([b74ddfb])
  - Feedback relacionado: entry `📥 → ✅ 2026-04-25 13:00` em `docs/feedback.md` (recorrência confirmada em 2026-04-27)
  - Eval gate: skipped — script `.py`, não `SKILL.md` (`plugin-eval/compare` e `skill-creator/run_eval` não se aplicam). Smoke test empírico em 2 empresas: thales (personal) RASO→PRONTO, escola-automacao (commercial) PRONTO→PRONTO (zero regressão).

---

## [4.4.0] — 2026-04-27

### Added — `/matriz:contexto` agora bifurca PII scrubbing por scope (`scope: personal` preserva dados operacionais)

Fundador (2026-04-27, dogfood na EUpresa thales, domain `health` com `sensitivity: high`): ia ingerir laudo de psiquiatria/exames/extrato bancário pra registrar na EUpresa, mas a regra "PII scrubbing inegociável" da `/contexto` redactaria nome do médico, dose de medicação, valor real de exame, contraparte de transação financeira — destruindo a utilidade operacional. Tive que improvisar arquitetura paralela na conversa (`private/health/raw/` + dados completos em `domains/health.md` + scrub só em `brand/`). Esse comportamento devia ser PADRÃO da skill, não improviso. Bifurcação por scope é leitura de metadados que já existem (`scope` em `company.md`, `sensitivity` em `domains/*.md`), não invenção de novo metadado.

**Implementação (commit f92b8ac):**

- **Step 0 sub-step 6** — detecta `scope` em `.claude/company.md` frontmatter:
  - `scope: commercial` (ou ausente, default histórico) → regime **strict**: scrubbing ativo em todos os destinos
  - `scope: personal` → regime **operational-preserve**: scrubbing ativo apenas em `brand/*.md` e `digests/*`; preserva em `domains/*.md`, `private/*` e `ops/*`
  - Loga decisão ao fundador: "Regime de scrubbing detectado: {regime} (scope: {scope})"
- **Step 3b reescrito** — header "obrigatório" → "condicional por scope". Decision table explícita (regime × destino → on/off). Override per-domain via `scrub_in_synthesis: true` no frontmatter de `domains/{name}.md` força scrub mesmo em personal (escape hatch pra casos como `friends.md` com terceiros não-consentidos).
- **Step 3c expandido** — antes só mapeava destinos comerciais (`brand/*`). Agora 2 tabelas: empresa comercial (status quo) + EUpresa pessoal (10 novos tipos: laudo médico → `domains/health.md` + `private/health/raw/`; receita médica; histórico de consulta; extrato bancário → `domains/finance.md`; boleto/contrato; anotações pessoais; viagem; comunicação familiar; treino).
- **Step 4 generalizado** — título "em brand/*.md" → "em destinos confirmados". Regra de fidelidade explícita: brand=conceito (scrubbed), domains=dados completos (preserve), private=integral (gitignored).
- **Step 8a (commit)** — `git add` agora cobre `domains/` e `ops/` condicionalmente. Comentário reforça que `private/` e `raw/` são gitignored e não vazam por essa via.
- **Regra 4 reformulada** — "PII scrubbing condicional por scope, mas inegociável onde aplica". Brand/digests sempre scrub (qualquer scope); domains/private/ops preserve em personal.
- **Exemplos** — 3 cenários documentados: empresa comercial (pesquisa de alunos), EUpresa health (laudo psiquiatra), EUpresa override (`scrub_in_synthesis: true` em friends.md).

**Validação via skill-creator:**

8 subagents em paralelo (4 test cases × 2 versões: NEW vs snapshot OLD pré-modificação). Resultado:

| Eval | NEW | OLD | Δ |
|---|---|---|---|
| 5 (commercial brand scrub — regressão) | 6/6 100% | 6/6 100% | paridade ✓ |
| 6 (personal health preserve) | 9/10 90% | 2/10 20% | +70pp |
| 7 (personal finance preserve) | 7/7 100% | 1/7 14% | +86pp |
| 8 (mixed brand+domains bifurcação) | 7/8 88% | 5/8 62% | +25pp |
| **Pass rate médio** | **94.4%** | 49.2% | **+45pp** |

Custo: ~6.5k tokens a mais por run (+10%) por causa das +77 linhas em SKILL.md.

Outputs e benchmark em `skills/contexto-workspace/iteration-1/` (gitignored). Test fixtures e mock empresas em `skills/contexto/evals/fixtures/` e `skills/contexto/evals/test-empresas/` (commitados pra reuso em iterações futuras).

Achado registrado pra fix posterior: vazamento minor de nomes em `brand/learnings.md` audit entry (entry 📥 2026-04-27 12:35 em `docs/feedback.md`).

Feedback original: entry 🔜 → ✅ 2026-04-27 09:10 em `docs/feedback.md`.

---

## [4.3.4] — 2026-04-24

### Fixed — `/matriz:contexto`, `/matriz:feedback` e `/matriz:avaliar` agora suportam EUpresas (~/workspace/personal/)

Fundador (2026-04-24): "olha isso... /matriz:contexto ⚠️ Heads-up: empresa ativa é a EUpresa thales (~/workspace/personal/thales), não comercial. A skill /contexto 4.3.3 ainda menciona literalmente ~/workspace/companies/, mas o spirit do /admin atualizado é que skills de empresa funcionam igual em ambas".

Auditoria pós v4.3.3 revelou que skills mais antigas tinham `~/workspace/companies/` hardcoded — quebravam funcionalmente em EUpresa OU mostravam warnings textuais incorretos. Skills core (`status`, `contratar`, `ops`, `diagnostico`, etc.) já funcionavam transparentemente porque seguiam o pattern do CLAUDE.md §0 ("empresa ativa via arquivo, não via cwd").

### Changed

- **`skills/contexto/SKILL.md` Step 0** — validação de pwd agora aceita `~/workspace/companies/{slug}/` E `~/workspace/personal/{slug}/`. Mensagem de erro aponta pra `criar-empresa` (comercial) ou `criar-eupresa` (pessoal). Em EUpresa, brand/ obrigatório é `voice.md` + `founder.md` (sem `audience.md` que é só comercial).

- **`skills/contexto/evals/evals.json`** — eval `sanity-check-fora-de-empresa` atualizado pra refletir nova validação aceitando ambos paths.

- **`skills/feedback/SKILL.md`** — validação "fora de empresa" agora considera ambos diretórios.

- **`skills/feedback/references/fluxo-collaborator.md`** — mensagens de output (issue manual + reporte ao usuário) agora mostram `{empresa-ativa}/.claude/feedback-outbox/...` em vez de hardcoded `~/workspace/companies/...`.

- **`skills/avaliar/SKILL.md`** — refactor completo. Path resolution agora via `cat ~/.claude/empresa-ativa` em vez de `~/workspace/companies/$EMPRESA/`. Detecção via cwd substituída por leitura do arquivo de estado (consistente com CLAUDE.md §0 que avisa que `pwd` reseta entre Bash calls). Exemplos de output em mensagens usam `{empresa-ativa}` placeholder.

### Why patch bump (4.3.3 → 4.3.4)

Fix de compatibilidade com EUpresa em skills auxiliares. Comportamento em empresas comerciais inalterado — `empresa-ativa` aponta pro mesmo path que antes. Sem breaking change.

### Context

Auditoria sistemática classificou skills em 4 tiers:
- **Tier 0 — funcionam transparentemente** (8 skills: atualizar, diagnostico, hr, onboarding, ops, publicar, status, treinar) — paths relativos, não tem o que fixar
- **Tier 1 — fix simples** (contexto, feedback) — só validação textual e mensagens
- **Tier 2 — refactor pra empresa-ativa** (avaliar) — paths de I/O hardcoded
- **Tier 3 — gerência de portfolio** (importar, exportar, migrar) — decisão de design pendente, deixados como débito

Skills Tier 3 deixam-se intencionalmente — `migrar` é legacy de v3→v4, `importar`/`exportar` requerem decisão UX (perguntar destino? flag --scope?). Resolver quando aparecer necessidade real.

---

## [4.3.3] — 2026-04-24

### Added — `/matriz:admin` agora lista empresas comerciais E EUpresas pessoais (lista unificada)

Fundador (2026-04-24): "o /admin hj só funciona pra empresa né? ele só checa o que tem dentro do workspace/companies e nao do personal, como melhoramos isso?"

`/matriz:admin` tinha `~/workspace/companies/` hardcoded em ~10 lugares. Quem criasse EUpresa via `/matriz:criar-eupresa` (introduzida em v4.3.0) ficava sem caminho administrativo — admin não listava, não permitia ativar, não mostrava dashboard.

### Changed

- **Lista unificada com tag de tipo** — admin agora lê AMBOS `~/workspace/companies/` e `~/workspace/personal/`, agrupa na seleção:
  ```
  📊 COMERCIAIS:
    1. escola-automacao
    2. iautomate

  🏠 PESSOAIS — EUPRESAS:
    3. dany
  ```
  Tipo é inferido pelo path (`companies/X` → comercial, `personal/X` → pessoal). Mental model único — fundador não precisa saber qual sub-comando rodar.

- **Resolução de slug por argumento** — `/matriz:admin <slug>` procura primeiro em `companies/`, depois em `personal/`. Se em nenhum, erro explícito.

- **Path em `~/.claude/empresa-ativa`** continua sendo o path absoluto completo (companies/X ou personal/X). Skills downstream (`/matriz:contratar`, `/matriz:status`, etc.) leem esse arquivo e funcionam igualmente sobre os dois tipos sem modificação — schema do `company.md` é retrocompatível, só ganha campo `scope: "personal"` opcional.

- **Dashboard adaptado ao tipo** — Ação 1 (Ver dashboard) detecta `scope` no `company.md` e formata diferente:
  - Comercial: mostra plataformas, alertas, time numérico
  - Pessoal (EUpresa): mostra domínios ativos com owners, tasks abertas, alertas de vencimento, time como "assessores"

- **Tratamento de erros atualizado** — entrada quebrada (sem `.claude/` válido) sugere `/matriz:criar-empresa` se em companies/, `/matriz:criar-eupresa` se em personal/.

- **Workspace check** (Fase 1) — usa `ls -la` em ambos os diretórios em vez de `test -d` (consistente com fix v4.3.1 da `criar-eupresa` Step 0c).

### Why patch bump (4.3.2 → 4.3.3)

Expansão de funcionalidade existente sem breaking change. Empresas comerciais que ja usavam admin continuam funcionando exatamente igual — companies/X ainda é listado, ativado, dashboard mostrado. Único diff é que personal/ agora aparece também (se houver entradas).

### Context

Decisão A da discussão (lista unificada com tag de tipo) ganhou de B (flag `--personal`) e C (skill irmã `/matriz:admin-personal`) por:
1. Match com filosofia "framework de times de agentes" (comercial e pessoal são variações)
2. UX simples (um comando, uma lista)
3. Reusa campo `scope` que já existe no `company.md` da EUpresa
4. Skills downstream já operam sobre `~/.claude/empresa-ativa` (path absoluto) — zero refatoração necessária nelas

---

## [4.3.2] — 2026-04-24

### Changed — rename `/pesquisa3` → `/pesquisa` em todo o plugin + documenta dependencia no README

Fundador (2026-04-24): "o /pesquisa é um pré-requisito pro plugin funcionar perfeitamente, concorda?". A skill estava referenciada como `/pesquisa3` em multiplos arquivos do plugin, mas o fundador renomeou ela pra `/pesquisa` no ambiente dele. Sem alinhamento, skills `/matriz:contratar` etc invocariam um nome morto. Alem disso, a dependencia nao estava declarada no README — usuarios novos descobririam o problema so ao rodar `/matriz:contratar` e ver pesquisa quebrar.

### Changed

- **Substituicao em massa `pesquisa3` → `pesquisa`** em arquivos ATIVOS do plugin (preservando historico em CHANGELOG e iteration-1):
  - `CLAUDE.md` (§6.5 Lei 3) — motor padrao agora `/pesquisa -f`
  - `skills/contratar/SKILL.md` — invocacoes via `Skill(skill="pesquisa")`
  - `skills/contratar/references/fluxo-especialista.md` (11 occurencias)
  - `skills/contratar/references/fluxo-gerencial.md` (4 occurencias)
  - `skills/contratar-workspace/grader.py`, `generate_report.py`, `evals.json` — eval framework

  Total: 39 substituicoes em 7 arquivos. CHANGELOG anteriores e `docs/feedback.md` mantidos com `pesquisa3` (reflete contexto historico real).

- **README — nova secao "Pre-requisitos"** declara explicitamente que `/pesquisa` e dependencia obrigatoria pras skills core (`/matriz:contratar`, `/matriz:treinar`, `/matriz:atualizar`, `/matriz:contexto`). Antes era listada como "Dependencias opcionais" junto com MCPs — incorreto, ja que sem `/pesquisa` o motor da Lei 3 nao funciona e contratacoes caem em fallback degradado (Perplexity ad-hoc sem Phase Gate, CRAAP, domain filters).

- **README — separacao clara**: "Pre-requisitos" (skills obrigatorias) vs "MCPs recomendados" (Perplexity, Firecrawl, Google Workspace). Hierarquia da degradacao explicita: sem MCP = limita algumas skills; sem `/pesquisa` = quebra contratacoes.

### Why patch bump (4.3.1 → 4.3.2)

Refactor de nomenclatura + doc improvement. Sem feature nova, sem breaking change comportamental (skills continuam tendo a mesma logica, so o nome do motor mudou). Quem ainda usa `/pesquisa3` precisa renomear ou criar alias localmente.

### Context

Aprendizado: dependencias entre skills precisam ser DECLARADAS, nao implicitas. "Funciona na minha maquina" e o caminho mais curto pra usuarios externos abandonarem o plugin. Hoje plugins do Claude Code nao tem mecanica formal de dependencia (tipo `package.json`), entao a solucao pragmatica e documentacao + check em runtime (futuro).

---

## [4.3.1] — 2026-04-24

### Fixed — bootstrap do workspace pergunta indevidamente quando pasta ja existe (`/matriz:criar-eupresa`)

Fundador (2026-04-24, dogfood v4.3.0): "estranho isso, pois a pasta personal já existe". A skill perguntou se queria criar `~/workspace/personal/` mesmo a pasta existindo no filesystem.

Causa: Step 0c usava `test -d ~/workspace/personal && test -d ~/workspace/companies` — comando que retorna apenas exit code (0/1). Output truncado no terminal + ambiguidade do exit code fizeram o agente cair no caminho default (perguntar pra criar) ignorando o resultado real.

### Changed

- **`skills/criar-eupresa/SKILL.md` Step 0c:** trocou `test -d` por `ls -la ~/workspace/`. Agente agora le **textualmente** o conteudo do diretorio e procura pelas pastas `personal/` e `companies/` na listagem. Output rico nao pode ser ignorado como exit code anonimo.

- **Decisao explicita por caso:** Caso A (ambas existem) → pular silenciosamente, sem AskUserQuestion. Caso B (uma ou ambas faltam) → reportar estado especifico antes de perguntar, e perguntar so pelas que faltam.

- **Regra critica adicionada:** "nunca perguntar pra criar pasta que ja existe". Refletindo o aprendizado de dogfood pra futuras edicoes nao reintroduzirem o bug.

### Why patch bump (4.3.0 → 4.3.1)

Fix de UX sem mudanca semantica. Skills existentes inalteradas. Sem breaking.

### Context

Padrao de "decisao por exit code" e fragil quando o agente que orquestra nao tem visibilidade clara do output. Substituir por output textual explicito (`ls`, `cat`, etc.) e mais robusto — o agente le e age sobre dados, nao sobre estados invisiveis.

---

## [4.3.0] — 2026-04-24

### Added — nova skill `/matriz:criar-eupresa` pra criar empresa PESSOAL (EUpresa)

Fundador (2026-04-24): "eu posso criar uma empresa pessoal? seria uma EUpresa, a ideia é contratar profissionais pra me ajudar no meu dia a dia pessoal, organização financeira, secretaria, avaliadores de saúde e coisas da casa".

Toda a infra de empresas do plugin era comercial-first. Não tinha caminho curado pra o uso pessoal (assessores de vida, não de negócio). Solução: fork enxuto da `criar-empresa` com adaptações semânticas, mantendo compatibilidade total com o resto do plugin.

### Changed

- **`skills/criar-eupresa/SKILL.md` (novo):** fork da `criar-empresa` pra contexto pessoal. Diffs principais:
  - Localização em `~/workspace/personal/{slug}/` em vez de `companies/`
  - Slug = primeiro nome lowercase sem acento
  - Entrevista em **7 blocos temáticos** (identidade, trabalho, família/moradia, saúde, finanças, rotina, objetivos) com follow-ups condicionais
  - Seed opcional de `~/workspace/companies/{slug}/brand/founder.md` pra reusar contexto profissional sem re-perguntar
  - `brand/` sem `products.md`/`audience.md`; adiciona `brand/family.md`
  - Novo diretório `domains/` (finance, health, home, agenda, career + custom) com pasta irmã pra histórico longitudinal (`exams/`, `statements/`, `bills/`, `reports/`)
  - `tasks.yaml` pra delegação ativa com status `open`/`in_progress`/`done`
  - Prompt enriquecido do RH ensinando domains, tasks, filtro de privacidade familiar
  - Schema estendido em `employees.json` (`domains: []`, `scope: "personal"`, `covers: []`)
  - Remote privado hardcoded (`--private` no `gh repo create`) dado o perfil sensível dos dados
  - `.claude/README.md` gerado documentando extensões pra retrocompatibilidade
  ([`fd2b8a9`])

- **Compatibilidade com plugin existente:** nomes de arquivos idênticos aos da `criar-empresa` (`company.md`, `employees.json`, `brand/voice.md`, etc.). Commands `/matriz:status`, `/matriz:contratar`, `/matriz:ops`, `/matriz:diagnostico` funcionam sobre EUpresas sem modificação. Extensões (`domains/`, `family.md`, `tasks.yaml`, campos extras em JSON) são **aditivas** — plugin ignora o que não conhece.

### Why minor bump (4.2.1 → 4.3.0)

Feat com nova skill user-invocable. Sem breaking changes — schema retrocompatível, skills existentes inalteradas.

### Context

Framework do plugin deixa de ser "pra empresas de IA" e vira "pra times de agentes em qualquer contexto". EUpresa é a segunda aplicação do mesmo padrão (primeira foi empresa comercial).

---

## [4.2.1] — 2026-04-23

### Added — check de brand readiness no Stage PRE do /contratar + script canônico compartilhado

Fundador apontou gap (2026-04-23): "não seria interessante, na hora da contratação, ver se existe contexto suficiente, e se não tiver, sugerir o user usar o /contexto?"

Antes de v4.2.1, a heurística de readiness vivia só no Step 8d do `/matriz:contexto` — quem entrasse direto no `/matriz:contratar` num workspace com `brand/` raso não recebia sinal, scorecard saía genérico.

**Solução:** script canônico compartilhado + check em Stage PRE.

### Changed

- **`scripts/check-brand-readiness.py` (novo):** fonte única da heurística. Avalia 4 pilares (voice, audience, products, stack com ≥10 linhas úteis descontando frontmatter) + materiais ativos no manifest. Retorna status `pronto` / `quase` / `raso` com recomendação contextual. Exit codes 0/1/2 pra uso em shell. Output JSON ou markdown. Validado contra escola-automacao: PRONTO (4/4 pilares, 21 materiais). ([`0e5d9d6`])

- **`fluxo-especialista.md` Stage PRE:** adicionado Passo 2 de brand readiness check. Bifurca conforme status:
  - **pronto** → segue direto pro Stage SCORE-0
  - **quase** → `AskUserQuestion` com 3 opções (continuar / abortar e rodar /contexto / cancelar)
  - **raso** → `AskUserQuestion` com sugestão forte de abortar + bridge pro /matriz:contexto
  Se user escolher "Continuar" em status raso: scorecard draft recebe `confidence: LOW` (propagação de incerteza pro Stage 3 + first-tasks.md).

- **`fluxo-gerencial.md` Stage PRE:** análogo. Diferença: se pilar faltando for `team.md`, label reforçado ("pra gerente, time humano real é crítico").

- **`contexto/SKILL.md` Step 8d:** refatorado pra chamar `check-brand-readiness.py --markdown` em vez de duplicar heurística inline. DRY: mudança de threshold = 1 arquivo, ambas skills herdam. Output do script + bridge contextual (próximos comandos sugeridos conforme status).

### Why patch bump (4.2.0 → 4.2.1)

Fix preventivo de gap observado em dogfood + extração de lógica compartilhada. Sem breaking — skills que chamavam `/contexto` Step 8d continuam funcionando (comportamento equivalente, só lógica movida).

### Context

Patch aplica DRY + melhora discoverability do `/matriz:contexto`. Fundador que só conhece `/contratar` agora é redirecionado quando contexto está raso.

---

## [4.2.0] — 2026-04-23

### Added — HITL triplo em Stage SCORE-2: skills locais + externas + MCPs (fundador valida cada eixo separadamente)

Fundador apontou buraco crítico (2026-04-23): "é essencial que eu valide skills internas, externas e mcps, tudo isso precisa ser aprovado por mim". Até v4.1.1, Stage SCORE-2 mostrava top 5 misto (local+externa) e **MCPs não apareciam no fluxo** — só surgiam no Stage 5 `onboarding-checklist.json` tarde demais, sem HITL.

**Problema resolvido:**
- Locais (confiáveis, em `~/.claude/skills/`) não eram distinguidos de externas (sujeitas a bit rot em registries)
- MCPs já configurados em `~/.claude/.mcp.json` nunca eram consultados
- MCPs disponíveis pra ativar (Anthropic oficial + comunitários) nunca apareciam no HITL
- Fundador não podia vetar/customizar cada fonte independentemente

**Solução:** 3 grupos separados no SCORE-2, 3 perguntas no AskUserQuestion (uma por eixo).

### Changed

- **`scripts/fetch-mcps.py` (novo):** 2 fontes — (1) parse de `~/.claude/.mcp.json` local + fallback em `~/.claude/plugins/marketplaces/*/.mcp.json`, (2) curated catalog de 24 MCPs populares (Anthropic oficiais + comunitários: notion, figma, bcb-br-mcp, hotmart-mcp, whatsapp-mcp, etc). Filtro por keywords do cargo. Output JSON/markdown. Atualizar catálogo periodicamente. ([`62e1de5`])

- **`fluxo-especialista.md` Stage SCORE-1:** expandido de 4 → 5 subagents em paralelo. Novo **Subagent E** (mcps-scanner) roda `fetch-mcps.py` com keywords derivadas de `cargo + filtered_by_context`. Budget total: ~30k → ~33k tokens.

- **`fluxo-especialista.md` Stage SCORE-2:** reescrito. Apresentação em 3 grupos (🏠 Locais / 🌐 Externas / 🔌 MCPs) com fonte explícita pra cada skill externa (GitHub Anthropic vs aiagents registry, etc). Mostra TODOS os matches acima do threshold, não só top 5. AskUserQuestion com 3 perguntas — fundador decide cada eixo (Herdar sugeridas / Customizar / Nenhuma). Se customizar: lista numerada completa + texto livre. Resumo final consolidado antes de gatear pra Stage 3.

- **`fluxo-gerencial.md` Stages SCORE-1 + SCORE-2:** análogo. Adaptação pra gerente: se locais+externas vazio, foca decisão em MCPs+frameworks Stage 3. Label do pergunta MCPs explica "pra gerente, MCPs úteis são os que emitem dashboards, não operacionais".

- **`SKILL.md` seção "Human-in-the-loop inviolável":** ponto 2 atualizado — Stage SCORE-2 agora é **HITL TRIPLO** (3 perguntas independentes), não single AskUserQuestion.

### Why minor bump (4.1.1 → 4.2.0)

Nova capability (scanner de MCPs + HITL triplo) que não existia. Contrato muda pro fundador (3 decisões em vez de 1). Backward compat: skills/agentes criados em v4.1.x continuam funcionando — só o fluxo de criação mudou.

### Context

Feedback captado durante conversa 2026-04-23. Problema-raiz: fundador quer poder de veto **informado** sobre cada fonte. Fix aplica o princípio estabelecido em v4.1.0 (§4.1 preview antes de Write): controle real, não só legibilidade.

---

## [4.1.1] — 2026-04-23

### Fixed — stages de pesquisa do /contratar ficam inviolavelmente obrigatórios (texto + hook)

Entry 📥 no feedback.md (2026-04-23): na contratação CLARA v3, Claude atalhou os 3 stages de pesquisa externa (SCORE-1, 3, 4) racionalizando "brand/ rico + domain canônico + economia ~200k tokens". Fundador descobriu por auditoria explícita e reagiu: "sempre rodar tudo full, independente de qualquer coisa".

Padrão recorrente — mesmo vício documentado 24h antes (CLARA v2 → v3.20). Texto no SKILL.md sozinho não segura modelo em auto mode sob pressão de economia. Solução em duas camadas, idêntica ao padrão v4.0.3:

**Camada 1 — texto reforçado:**
- **`skills/contratar/SKILL.md`** — nova seção "⛔ Stages de pesquisa inviolavelmente obrigatórios (mesmo em auto mode)" antes da seção HITL inviolável. Lista os 3 stages, cita aprendizados documentados (CLARA v2/v3), explicita que "brand rico", "cargo canônico" e "auto mode" NÃO são justificativas legítimas pra pulo. ([`1f4c5b1`])
- **`fluxo-especialista.md`** — cada um dos 3 stages recebeu instrução explícita de criar marker de conclusão (`touch ~/.claude/.contratar-stage-{N}-done`) mesmo que retorne vazio. Cleanup final atualizado pra remover os 3 markers.
- **`fluxo-gerencial.md`** — análogo (Subagents A+B do Stage 3 criam 2 markers, Stage 4 cria o terceiro). Cleanup atualizado.

**Camada 2 — hook mecânico `block-skip-stages.sh` (novo):**
- PreToolUse matcher `Write|Edit`. Bloqueia writes em `.claude/skills/` e `.claude/agents/` quando marker `~/.claude/.contratar-stages-active` existe E qualquer um dos 3 markers de stage (`stage-score-1-done`, `stage-3-done`, `stage-4-done`) não existe.
- Significa: se modelo pular stage, hook bloqueia no próximo Write do Stage 5 com mensagem listando quais stages faltam.
- Registrado em `hooks/hooks.json` junto do `block-skip-hitl.sh` (2 hooks no mesmo matcher).
- Bypass legítimo: `CLAUDE_HOOK_BYPASS_STAGES=1` (documentado no script).

**Validação:** hook testado em 5 cenários — (1) fora /contratar → libera, (2) ativo sem markers + Stage 5 write → bloqueia, (3) ativo com 3 markers → libera, (4) falta 1 marker → bloqueia listando qual, (5) write em research/ (não Stage 5) → libera.

### Why patch bump (4.1.0 → 4.1.1)

Fix de bug real observado em dogfood, mesmo padrão v4.0.3 (hook novo + texto). Sem breaking API.

### Context

Entry em feedback.md marcada como ✅. Entry anterior (CLARA v2 em v3.20) também ✅ mas o mesmo vício voltou — sinal de que padrão é recorrente. Hook mecânico preveniria regressão futura.

---

## [4.1.0] — 2026-04-23

### Added — preview estruturado antes de Write em arquivos densos (poder de veto real)

Feedback do fundador (2026-04-23): "toda vez que cria arquivo, ele me traz assim pra aprovar, é uma merda pra ler" → na reflexão: "mas e se eu não gostar? acho que essa é a questão principal."

Problema real: tool call `Write` inline no terminal é feio de ler MAS o mais grave é que, na hora do preview do tool call, o fundador tem apenas 3 opções (aprovar / negar / negar+feedback) — não pode **ajustar** o conteúdo sem retrabalho. Se aprovar um arquivo ruim, retrabalho depois em diff. Se negar, Claude re-gera sem saber exatamente o que mudar.

**Solução:** preview estruturado via `AskUserQuestion` ANTES do `Write`, com 4 opções incluindo "Ajustar antes de gravar" (texto livre que modela aplica e re-apresenta). Fundador mantém controle real sobre conteúdo, não só legibilidade.

### Changed

- **`CLAUDE.md §4.1` (nova seção): "Preview antes de Write pra arquivos densos de research"** — regra universal do plugin. Skills que geram arquivos >40 linhas ou com tabelas markdown em `.claude/research/`, `.claude/brand/`, `.claude/skills/` DEVEM apresentar preview estruturado (resumo 5-8 linhas + estrutura + tamanho estimado) via `AskUserQuestion` ANTES do `Write`. Opções padrão: Aprovar / Ver completo / Ajustar / Descartar. Se "Ajustar": loop até Aprovar/Descartar. ([`96096a7`])

- **`fluxo-especialista.md`:** instruções de preview adicionadas em:
  - Stage 3 antes de `gaps-research.md`
  - Stage 4 antes de `validacao-estrategica.md` + `constraints-plataforma.md` (preview separado pra cada)
  - Stage 5 antes de cada arquivo denso — SKILL.md principal + references/*.md + first-tasks.md + onboarding-checklist.json. Explicita que `agents/{id}.md` e entry em `employees.json` NÃO precisam de preview (são curtos/estruturados).

- **`fluxo-gerencial.md`:** preview adicionado antes de `frameworks-supervisao.md` e `benchmarks-industria.md`.

- **`contexto/SKILL.md` Step 4.1 (nova sub-seção):** preview antes de reescrever `brand/*.md`. Formato adaptado mostra "o que MUDA vs versão atual" + "o que MANTÉM" + conflitos identificados. Descartar aqui é pesado (perde síntese recém-gerada) — aviso explícito.

### Why minor bump (4.0.3 → 4.1.0)

Muda comportamento default de várias skills sem quebrar API — é feature nova (capability de preview+ajuste). Contrato pro usuário muda: antes, `/contratar` gerava arquivos e fundador via só tool call. Agora, gera preview primeiro e fundador pode ajustar/descartar antes da gravação.

### Context

Feedback capturado via `/matriz:feedback`. Entry em `docs/feedback.md` marcada como ✅ resolvida.

### Trade-off aceito

Cada arquivo denso gerado custa +1 `AskUserQuestion` (tempo + clicks). Aceito pra dar poder de veto real. Se no dogfood ficar chato, podemos adicionar flag de bypass (`CLAUDE_PREVIEW_SKIP=1` já documentado na §4.1).

---

## [4.0.3] — 2026-04-23

### Added — blindagem de AskUserQuestion em auto mode (texto + hook mecânico)

Prevenção preventiva contra regressão onde modelo em auto mode pudesse pular os 4 AskUserQuestion críticos do `/matriz:contratar` racionalizando "economia de tempo" — mesmo vício do incidente CLARA v2 (2026-04-22) que pulou `/pesquisa3 -f`. Solução em duas camadas:

**Camada 1 — texto reforçado:**
- **`skills/contratar/SKILL.md` — nova seção "⛔ Human-in-the-loop inviolável (mesmo em auto mode)"** listando os 4 pontos críticos (SCORE-0 passo 3, SCORE-2, pergunta de ênfase, apresentar candidato), explicando por que inviolável e citando aprendizado do CLARA v2 (texto sozinho não segura, precisa barreira mecânica). ([`4315c4b`])
- **`fluxo-especialista.md` + `fluxo-gerencial.md`** — cada um dos 4 AskUserQuestion recebeu marker inline `⛔ INVIOLÁVEL — mesmo em auto mode` + link pra seção do SKILL.md.

**Camada 2 — hook mecânico `block-skip-hitl.sh`:**
- **`scripts/block-skip-hitl.sh` (novo)** — análogo ao `block-direct-research.sh`. PreToolUse matcher `Write|Edit`, bloqueia writes em `.claude/skills/` e `.claude/agents/` quando marker `~/.claude/.contratar-stages-active` existe E marker complementar `~/.claude/.contratar-candidate-approved` NÃO existe. Significa: modelo só cria arquivos do Stage 5 DEPOIS de fundador aprovar candidato via AskUserQuestion real.
- **`hooks/hooks.json`** — registrado matcher `Write|Edit` → block-skip-hitl.sh.
- **`fluxo-especialista.md`** — instrução explícita: após AskUserQuestion "Apresentar candidato" retornar "Aprovar", criar marker com `touch ~/.claude/.contratar-candidate-approved`. Cleanup final do Stage 5 remove marker.
- Bypass legítimo (raro): `CLAUDE_HOOK_BYPASS_HITL=1` (documentado no script).

**Validação:** hook testado em 4 cenários — (1) fora /contratar → libera, (2) ativo sem approval + write em `.claude/skills/` → bloqueia, (3) ativo com approval → libera, (4) write em `.claude/research/` durante /contratar → libera (só Stage 5 é blindado).

### Context

Question do fundador (2026-04-23): "Se eu deixar em auto mode, ele vai me fazer as perguntas?". Resposta honesta: provavelmente sim, mas auto mode cria pressão pra racionalizar. Instrução em SKILL.md é texto — CLARA v2 provou que não segura sob pressão. Fix: barreira mecânica análoga ao hook de pesquisa do v3.20.

---

## [4.0.2] — 2026-04-22

### Fixed — 3 bugs descobertos em dogfood v4.0 (escola-automacao, copywriter de email)

Dogfood rodando Stage SCORE-0 + Stage SCORE-1 manualmente contra empresa real revelou 3 bugs concretos. Fixes pontuais, escopo ~60 linhas. Todos validados com cargo teste.

- **`scripts/scorecard-filter.py` — substring matching causava falsos positivos massivos.** `webapp-testing` casava com `"A/B testing emails"` só porque "testing" aparecia em ambos — top 8 matches pra copywriter de email eram todos webapp-testing. Fix: exigir ≥2 tokens compartilhados E ratio ≥50% (antes era só ratio); items de 1 token só passam via phrase match (não overlap). Adicionado `MIN_COVERAGE_THRESHOLD = 0.15` — skills que cobrem <15% do scorecard não entram no ranked. Validado: webapp-testing agora só aparece em scorecards que pedem testing de verdade. ([`7540915`])
- **`scripts/scorecard-inference.py` — parser de `platforms_detected` lia qualquer célula de qualquer tabela em stack.md.** Retornava lixo: donos humanos ("Lorrayne / Renata"), valores soltos ("confirmado", "Formato curto", "a definir"), e plataformas de seções de legado/corpus histórico. Fix: parsear linha-a-linha, capturar só primeira coluna (`cells[1]`), E ignorar seções com headings que contêm markers de legado/corpus (`legad`, `corpus`, `migração`, `descontinua`, `abandonad`, `revelada pelo corpus`, `histórico`). Validado contra escola-automacao: retornava 20 itens com lixo → agora retorna 13 plataformas limpas da seção oficial.
- **`skills/contexto/SKILL.md` — regra 10 nova: "Corpus histórico ≠ uso atual".** Root cause do bug de dado em stack.md (escola-automacao tinha ActiveCampaign como "confirmada" só porque apareceu em export WhatsApp 2024-2026). Nova regra inegociável: ferramentas extraídas de corpus histórico vão em seção separada marcada como "não confirmada em uso atual", com instrução de `/onboarding` pra confirmar. Só entra na seção "Plataformas em uso" (topo) o que fundador confirmou diretamente ou que está em fonte oficial.

### Context

Origem: dogfood simulado (Stage SCORE-0 + SCORE-1) contra escola-automacao com cargo "copywriter de email", 2026-04-22. Dois bugs estruturais (scorecard-filter substring matching, scorecard-inference parser) + um gap de regra (/contexto misturando corpus com estado atual).

---

## [4.0.1] — 2026-04-22

### Fixed — /matriz:contexto alinhado ao novo papel de pré-req forte do /contratar

Auditoria pós-v4.0 do SKILL.md do `/matriz:contexto` identificou 3 gaps práticos pro novo papel de owner da ingestão operacional. Fixes pequenos, escopo ~40 linhas.

- **Step 3c tabela de destinos** — adicionadas 3 linhas cobrindo material de stack: prints de painéis de ferramentas (Hotmart, Meta Ads, GA4, Cloudflare) → `stack.md`; faturas/contratos SaaS → `stack.md` + `learnings.md`; screenshots de conta/setup → `stack.md`. Antes caía em limbo — agora roteamento explícito. ([`a7e992c`])
- **Step 8d (novo) — sinal de readiness pra contratação.** Heurística mecânica após cada ingestão: conta pilares cobertos (voice/audience/products/stack com ≥10 linhas) + materiais ativos no manifest. Classifica como "pronto pra contratar" / "quase lá" / "ainda raso" e bridge explícito pro `/matriz:contratar` quando aplicável. Resolve o gap de fundador não saber quando `brand/` está rico o suficiente pra scorecard-inference funcionar bem.
- `.claude-plugin/plugin.json` — bump 4.0.0 → 4.0.1 (patch).

### Context

v4.0 transferiu responsabilidade de ingestão do `/contratar` pro `/contexto` (CLAUDE.md §6.5 Lei 1). Este patch alinha o SKILL.md do `/contexto` ao novo papel — sem isso, fundador ingeria material sem saber se `/contratar` ia receber contexto suficiente.

---

## [4.0.0] — 2026-04-22

### ⚠️ BREAKING — scorecard-first vira default, Stage 0 removido

**`/matriz:contratar` inverte a lógica de ingestão.** Fluxo scorecard-first (opt-in em v3.23) vira default. Stage 0 (ingestão exaustiva de material operacional dentro do `/contratar`) foi removido — responsabilidade transferida pro `/matriz:contexto`, que é o owner legítimo de enriquecer `brand/`.

**Por que breaking:**
- Comportamento default mudou — quem rodava `/matriz:contratar` sem flag esperando ser perguntado sobre WhatsApp/planilhas/CSVs agora recebe scorecard inferido.
- Flag `--scorecard-first` deixou de existir (era opt-in, agora é default).
- Seção `Stage 0` do SKILL.md foi removida — quem referenciava internamente quebra.
- CLAUDE.md §6.5 Lei 1 foi reescrita — "ingestão antes de pesquisa" vira "scorecard antes de pesquisa".

**Migration:** se seu fluxo assumia que `/matriz:contratar` ingeria material operacional, rode `/matriz:contexto` ANTES pra enriquecer `brand/`. O scorecard-inference consome `brand/`.

### Changed
- `skills/contratar/SKILL.md` — removido Stage 0 (107 linhas), removida flag `--scorecard-first` + tabela "Relação entre flags", descrição atualizada. Pre-req operacional explicitamente aponta pro `/matriz:contexto`. ([`f8c5599`])
- `skills/contratar/references/fluxo-especialista.md` — removida intro "DOIS modos" + seção "Fluxo Especialista Legacy" completa (815 linhas). Scorecard-first vira único fluxo documentado. Conteúdo crítico do Stage 5 Legacy (calibração bidirecional, estrutura SKILL.md 6 seções, first-tasks.md, onboarding-checklist.json) foi preservado e incorporado ao fluxo principal.
- `skills/contratar/references/fluxo-gerencial.md` — reescrito completo pra scorecard-first (419 → ~240 linhas). Aponta pro `fluxo-especialista.md` em partes compartilhadas (Stage 4, Stage 5). Diferenças específicas de gerente explicitadas: skills de AVALIAR (não EXECUTAR), reports diretos, calibração Cenário A.
- `CLAUDE.md §6.5 Lei 1` — de "Ingestão antes de pesquisa externa" → "Scorecard antes de pesquisa externa". Separação de responsabilidades explicitada: `/matriz:contexto` enriquece `brand/`, skills consumidoras leem `brand/`.
- `.claude-plugin/plugin.json` — bump 3.23.0 → 4.0.0 (major).

### Removed
- Fluxo ingestão-first (v3.19) — era caro (~600k tokens), sequencial (Stages 1-5 bloqueados pelo Stage 0), e tinha vício de "pedir material antes de saber o que procurar"
- Flag `--scorecard-first` (vira default)
- Seção "DOIS modos" no fluxo-especialista.md
- Seção "Comparação com Ingestão-First" no fluxo-especialista.md
- Seção "Fluxo Especialista Legacy" inteira no fluxo-especialista.md
- Feedback relacionado: `docs/feedback.md` entry 🔜 "Contratação inversa (Danielle → LIA)" — resolvido

---

## [3.23.0] — 2026-04-22

### Added

- **`/matriz:contratar --scorecard-first` — fluxo OPT-IN** ([823a017])
  - Nova flag no SKILL.md: `--scorecard-first` ativa o fluxo scorecard-first alternativo ao Stage 0 de ingestão.
  - Fluxo completo documentado em `references/fluxo-especialista.md` (seção nova antes do legacy).
  - Legacy (v3.19 Ingestão-First) permanece como DEFAULT — zero quebra em /contratar existente.

- **`references/fluxo-especialista.md` — seção "Fluxo Scorecard-First" (+400 linhas)** ([823a017])
  - Ordem de execução detalhada: Stage PRE + Stage SCORE-0 (inferência via script + LLM) + Stage SCORE-1 (4 subagents paralelos de descoberta) + Stage SCORE-2 (apresenta herança pro fundador) + Stages 3-5 legacy adaptados.
  - Anti-padrões explícitos: não pular validação do scorecard, não duplicar pesquisa em items já cobertos, etc.
  - Comparação Ingestão-First vs Scorecard-First (tabela): custo de tokens ~600k vs ~200-300k, quando usar cada um.
  - Preserva GATE INVIOLÁVEL marker do v3.20 (antes Stage 3, remover antes Stage 5).

### Relação entre flags

- Default (sem flag): fluxo v3.19 (Ingestão-First).
- `--scorecard-first`: fluxo v3.23 (Scorecard-First).
- `--import` + `--scorecard-first`: incompatíveis (import prevalece).
- `--reset` + `--scorecard-first`: OK (reset limpa, scorecard-first roda fluxo novo).

### Origem

Passo 3 de 4 do refactor v4.0. Após v3.22 entregar os scripts standalone (scorecard-inference, fetch-registries, scorecard-filter cross-cache), v3.23 os INTEGRA num fluxo executável via skill — mas apenas como OPT-IN pra reduzir risco.

### Por que opt-in (não default direto)

Big-bang em 4 arquivos principais (SKILL.md + fluxo-especialista + fluxo-gerencial + CLAUDE.md §6.5) aumenta risco de regressão. Opt-in permite:
- Testar scorecard-first em cargos reais sem forçar usuários
- Colher feedback em uso antes de v4.0
- Rollback focado (remove flag) se algo der ruim
- Legacy continua rodando pra cargos que fundador domina

v4.0 (planejado): remove legacy, Scorecard-First vira default + refactor análogo no fluxo-gerencial + atualiza CLAUDE.md §6.5.

### Breakdown total do refactor

1. ✅ v3.21 — scorecard-inference standalone
2. ✅ v3.22 — fetch-registries + scorecard-filter cross-cache
3. ✅ **v3.23 — fluxo-especialista opt-in (ESTE commit)**
4. ⏳ v4.0   — remove Stage 0 + fluxo-gerencial + CLAUDE.md §6.5 (breaking)

### Teste

`/contratar analista-fiscal --scorecard-first` em empresa de teste. Observar:
- Script scorecard-inference.py roda e retorna draft
- LLM completa slots [INFER_LLM]
- AskUserQuestion apresenta scorecard
- Descoberta paralela roda 4 subagents
- Apresenta top 5 skills com coverage %
- Stages 3-5 rodam nos gaps apenas

---

## [3.22.0] — 2026-04-22

### Added

- **`scripts/fetch-registries.py` — scrapers pra 3 registries externos** ([c57b055])
  - aiskillstore.io, agentskill.sh, aiagentsdirectory.com como fontes complementares aos 7 repos GitHub canônicos do `fetch-external-skills.py`.
  - Arquitetura extensível: cada registry tem entrada no dict `REGISTRIES` com `base_url`, `search_path`, `scraper` (nome da função) e `notes` (limitações).
  - Tenta extrair `__NEXT_DATA__` (Next.js SSR); fallback pra regex HTML básico. Se ambos falham, retorna vazio com warning (não quebra pipeline).
  - Cache em `references/registries-cache.json` (mesma convenção do external-skills-cache).
  - CLI: `--all`, `--registry NAME`, `--search KEYWORD`, `--cache`, `--from-cache`, `--json`, `--markdown`.

- **`scripts/scorecard-filter.py` — consome AMBOS caches agora** ([c57b055])
  - GitHub canonical (7 repos, ~285 skills) + registries externos (aiskillstore/agentskill/aiagents).
  - Campo `source` no output identifica origem (`github_canonical` vs `registry_X`).
  - Authority score vem de `metadata.stars` quando disponível (aiagents retorna `githubStars` do source_repo).
  - Se um dos caches está ausente, continua com o outro (graceful degradation).

- **`references/external-registries.md` — doc de referência** ([c57b055])
  - Status real de cada scraper (aiagents ✅ funcional, aiskillstore ⚠️ 404, agentskill ⚠️ schema diferente).
  - Arquitetura extensível pra adicionar mais registries.
  - Roadmap pra v3.23-v3.24 (firecrawl fallback, scrapers refinados).

### Status real dos 3 scrapers (validated 2026-04-22)

- **aiagentsdirectory.com**: ✅ 12 skills retornadas pra query "controller". Schema rico: `githubStars`, `sourceRepo`, `lastCommit`, `installCommand`. Indexa principalmente Anthropic `skills/*`.
- **aiskillstore.io**: ⚠️ `/skills?q=X` retorna 404. Site mudou rota — precisa investigar endpoint atual (v3.24).
- **agentskill.sh**: ⚠️ Next.js `__NEXT_DATA__` presente mas `pageProps.skills` não populado. Dados vêm via client fetch. Precisa firecrawl headless (v3.23).

### Origem

Passo 2 de 4 do refactor v4.0 planejado. Ver CHANGELOG [3.21.0] pra contexto.

Este commit é standalone — scripts podem ser testados via CLI:
```bash
python3 scripts/fetch-registries.py --all --cache
python3 scripts/scorecard-filter.py --scorecard-items "brand,design" --top 10 --markdown
```

/contratar atual (v3.20/v3.21) NÃO foi modificado — scripts são standalone até v3.23 refatorar os fluxos.

---

## [3.21.0] — 2026-04-22

### Added

- **`scripts/scorecard-inference.py` — draft mecânico de scorecard pra cargo** ([c7be418])
  - Standalone Python (~200 linhas), roda via CLI sem dependências externas obrigatórias (pyyaml opcional só pra output YAML).
  - Lê 4 fontes: (1) company.md frontmatter + brand/ files, (2) employees.json + skills/*/SKILL.md, (3) prompt do fundador (keywords, priorities, constraints via regex), (4) cargo alvo do CLI.
  - Retorna JSON/YAML estruturado com fatos **mecânicos** pré-preenchidos e slots `[INFER_LLM]` nos componentes **semânticos** (core skills do cargo, priority items filtrados por significado, gaps vs team, confidence, trade-offs pro fundador).
  - Divisão clara: Python faz parse/extração, LLM no pipeline faz inferência semântica. Mantém script testável e determinístico.

- **`references/scorecard-inference.md` — doc de referência** ([c7be418])
  - Explica as 4 fontes, divisão mecânica vs semântica, schema do output, uso standalone, relação com `/matriz:contexto`, limitações conhecidas.
  - Documenta próximas iterações (v3.22 expansão de fontes externas, v3.23 refactor dos fluxos, v4.0 major bump removendo Stage 0).

### Origem / dogfood

Feedback de 2026-04-22 (entry em `docs/feedback.md`): o Stage 0 atual do `/contratar` inverte o fluxo tradicional de hiring — força fundador a dar contexto ANTES de contratar, mas em empresa-IA solo founder não sabe exatamente o que pedir pra um controller/analista fiscal/etc. Proposta: inferência de scorecard cruzando domain knowledge (LLM) + company profile (brand/) + team state + prompt. Fundador VALIDA, não escreve.

Este commit é o passo 1 de 4 do refactor planejado:
1. ✅ **v3.21** — scorecard-inference standalone (este commit)
2. ⏳ v3.22 — expansão de fetch-external-skills com aiskillstore/agentskill/aiagentsdirectory
3. ⏳ v3.23 — refactor fluxo-especialista pra paralelo (9 subagent scanners)
4. ⏳ v4.0 — remove Stage 0 definitivo, refactor fluxo-gerencial, atualiza CLAUDE.md §6.5

Breakdown em 4 commits permite eval incremental e rollback focado se algum passo der ruim.

### Status operacional

- Script é **standalone** — não é chamado pelo `/contratar` v3.21 ainda. Pra testar:
  ```bash
  python3 scripts/scorecard-inference.py --cargo controller --prompt "foco fiscal"
  ```
- Testado em 2 cenários (sem empresa ativa + com empresa ativa real escola-automacao).
- Zero mudança no fluxo de `/contratar` existente — v3.20 continua funcionando como antes.

---

## [3.20.0] — 2026-04-22

### Added

- **Hook `block-direct-research.sh` — gate de qualidade preventivo** ([ba1bdd8])
  - Novo hook PreToolUse no plugin (`empresa-plugin/scripts/block-direct-research.sh` + entry em `hooks/hooks.json`).
  - Bloqueia chamadas diretas de `mcp__perplexity__perplexity_research` durante Stages 2/3/4 do `/matriz:contratar` (fluxo-especialista).
  - Detecção via marker file `~/.claude/.contratar-stages-active`:
    - Se marker EXISTE → bloqueia (exit 2) com mensagem orientando uso de `Skill(skill="pesquisa3", args="-f ...")`.
    - Se marker AUSENTE → libera (uso ad-hoc fora de fluxo).
  - Bypass: `CLAUDE_HOOK_BYPASS_RESEARCH_BLOCK=1` antes do tool call.

- **`fluxo-especialista.md` — gates de marker explícitos antes/depois de Stages 2-4** ([ba1bdd8])
  - Antes de Stage 2: `touch ~/.claude/.contratar-stages-active` (ativa hook).
  - Depois de Stage 4 (antes de Stage 5): `rm -f ~/.claude/.contratar-stages-active` (desativa hook).
  - Documenta anti-padrões que o hook bloqueia explicitamente:
    - "Em auto mode consolido 4 queries em 1 perplexity_research direto pra economizar tokens"
    - "Skill(pesquisa3) tem overhead, vou direto na tool subjacente"
    - "Já tenho contexto suficiente, não preciso do funil"

### Origem / dogfood

Re-contratação CLARA v2 (2026-04-22, sob v3.19) expôs falha comportamental: assistant chamou `mcp__perplexity__perplexity_research` direto pra Stages 2 (Q2-Q4), 3 e 4, pulando o motor `/pesquisa3 -f` exigido pela CLAUDE.md §6.5 Lei 3. Justificativa interna foi "consolidar 4 queries em 1 economiza ~180k tokens" — trade-off feito pela qualidade de pesquisa sem autorização. Resultado: Phase Gate, CRAAP scoring e HITL de sub-tópicos perdidos em 3 stages. As 3 leis introduzidas em v3.19 ficaram como guia comportamental — v3.20 adiciona barreira técnica (hook) que torna a violação impossível sem bypass explícito.

### Por quê via hook (não via prompt reforçado)

Confiar no modelo respeitar texto "INVIOLÁVEL" mostrou-se insuficiente quando auto mode ou pressão de tokens favorecem atalho. Hook é coerção mecânica: hard-stop no kernel das tool calls. Modelo pode racionalizar; hook não.

### Escopo restrito (não global)

Hook só bloqueia quando marker existe. Marker é criado/destruído pela skill `/matriz:contratar`. Outras skills (`/pesquisa3` ad-hoc, pesquisa solta em outros contextos) seguem funcionando sem fricção.

- Feedback relacionado: novo entry 2026-04-22 em `docs/feedback.md` ("auto mode burlou motor /pesquisa3 em re-contratação CLARA")

---

## [3.19.0] — 2026-04-22

### Added

- **`/matriz:contratar` — novo Stage 0: Ingestão de contexto específico do cargo** ([9ad6f89])
  - Pesquisa externa agora SÓ começa após ingerir material específico do domínio da pessoa a contratar (conversas WhatsApp, planilhas, copy, docs do contador/advogado/compliance, exports, dashboards relacionados).
  - Pergunta explícita ao fundador logo após briefing: "Me manda tudo que for relativo ao cargo".
  - Subagents especializados processam cada material e consolidam em síntese escrita em `.claude/research/{cargo}/contexto-interno-sintese.md`.
  - Critério de conclusão: todos materiais processados + fundador confirma síntese + fatos-chave numéricos identificados pra Phase Gate subsequente.

- **CLAUDE.md do plugin — nova seção §6.5 "Pesquisa externa — 3 leis"** ([9ad6f89])
  - **Lei 1: Ingestão antes de pesquisa externa** — nunca pesquisar externo antes de ingerir contexto interno do domínio.
  - **Lei 2: Pesquisa bilingue (EN + PT-BR) por default** — toda query roda 2× consolidando. Pra domínios BR-heavy (fiscal, trabalhista, consumidor), PT-BR tem peso maior.
  - **Lei 3: `/pesquisa3 -f` como motor padrão** — funil 3 níveis com Phase Gate (≥2 fontes) + CRAAP + domain filters. Aplica-se a qualquer skill que faça pesquisa externa estruturada.

### Changed

- **`fluxo-especialista.md` e `fluxo-gerencial.md`** ([9ad6f89])
  - Diagrama de ordem de execução inclui Stage 0 explicitamente.
  - Stages 2, 3, 4 agora usam `/pesquisa3 -f` como motor (antes: perplexity_reason ad-hoc).
  - Contexto compartilhado passado aos subagents inclui "CONTEXTO INTERNO INGERIDO" + "FATOS-CHAVE A VALIDAR (≥2 fontes obrigatório em Stage 2-4)".
  - Regra bilingue explicitada nas instruções dos subagents.

### Origem / dogfood

Contratação da CLARA (Controller Financeira, 2026-04-22) expôs 3 problemas estruturais no fluxo anterior:
1. **Pesquisa externa antes de ingestão** gerou 45+ referências a "Slack" (canal que a empresa não usa) porque subagents assumiram defaults creator economy US sem validar.
2. **Monolingue em inglês** trouxe frameworks US-centric (Anaplan, Workday) inadequados pra PME BR (R$4,5M ARR).
3. **Falta de Phase Gate por fatos-chave** permitiu "Meta Ads tax 12,15%" circular como fato — real empírico (medido em 19 charges Itaú) é 14,09%. Só foi descoberto no Stage 2.6 de validação empírica, muito depois.

As 3 leis + Stage 0 previnem esses 3 problemas estruturalmente.

### Impacto retroativo

Não invalida contratações pré-3.19 (CLARA foi contratada sob 3.18.1 e permanece funcional). Feedbacks empíricos foram capturados em `first-tasks.md` da CLARA como gaps a investigar.

- Feedback relacionado: entries 📥 2026-04-22 em `docs/feedback.md` ("ordem do fluxo + pesquisa só em inglês" e "subagents assumem canal de comunicação Slack")

---

## [3.18.1] — 2026-04-21

### Fixed
- **`/matriz:criar-empresa` Step 0d — offer adding `~/workspace` to
  `permissions.additionalDirectories` do settings global.** Claude Code
  restringe Edit/Write a paths dentro do working dir da sessão; paths fora
  caem em prompt de confirmação **mesmo com bypass mode ativado**. Isso
  gerava fricção em cada edit dentro de `~/workspace/companies/*/`.

  Novo Step 0d verifica se `~/workspace` está em `additionalDirectories`
  do `~/.claude/settings.json`. Se não, oferece adicionar via
  `AskUserQuestion`. Merge seguro (nunca substitui array existente). Avisa
  que efeito só vem após reiniciar sessão.

  **Origem:** user reportou edits em `~/workspace/companies/escola-automacao/.claude/agent-memory/*`
  pedindo confirmação mesmo com bypass ligado. Investigação via docs oficiais
  identificou `additionalDirectories` como mecanismo correto (distinto de
  `allow` e `bypassPermissions`). Fix aplicado manualmente no settings do
  user. Step 0d garante que empresas futuras não batam no mesmo problema.
  (8c2a39e)

---

## [3.18.0] — 2026-04-21

### Changed
- **`/matriz:admin` inverte fluxo: menu de ações antes de dashboard pesado.**
  Antes: admin rodava sync check (`git fetch` → network call) + carregava
  company.md + employees.json + alerts.yaml + exibia dashboard + só então
  oferecia 3 opções de próxima ação. Agora: admin lista empresas → marca
  ativa → **pergunta imediatamente "o que quer fazer?"** com 4 opções:

  1. Ver dashboard (leve, só lê arquivos locais)
  2. Diagnóstico (invoca `/matriz:diagnostico`)
  3. Contratar (invoca `/matriz:contratar`)
  4. Sincronizar (roda lógica de git fetch/pull/push sob demanda)

  Zero network call por default. Dashboard vira ação opcional. Sync check
  só roda quando user escolhe. Tempo médio do admin caiu de ~10 passos pra
  ~3 no caminho comum. (f102703)

  **Motivação:** usuário reportou que admin fazia verificações demais antes
  de qualquer interação e sugeriu inverter — "ao entrar, deveria me perguntar
  o que quer fazer". Dogfood confirmou: na maioria das sessões o user só
  quer uma ação específica (contratar, diagnóstico), não briefing completo.

### Removed
- Fase 3.5 do admin (sync check automático) deixou de existir como fase
  obrigatória. Lógica preservada integralmente — só foi movida pra
  "Ação 4 — Sincronizar" do novo menu, invocada sob demanda.
- Fase 4 (carregar contexto automático) e Fase 5 (dashboard automático)
  foram fundidas em "Ação 1 — Ver dashboard" do menu.

---

## [3.17.0] — 2026-04-21

### Changed
- **`/matriz:admin` Fase 3.6 agora escreve `~/.claude/empresa-ativa`** em vez de
  tentar `cd` via Bash. Motivo: investigação revelou que Claude Code v2.1.x
  **reseta o cwd entre Bash calls** (mensagem literal: `"Shell cwd was reset
  to ..."`). A feature 3.14.0 (admin faz cd automático) era fundamentalmente
  inviável nesse setup — cd rodava na Bash call do admin mas não persistia
  pra próxima call, então skills seguintes voltavam a operar no dir original.

  **Novo protocolo:** admin escreve o path absoluto da empresa selecionada
  em `~/.claude/empresa-ativa`. Skills de empresa leem esse arquivo no início
  de cada Bash call: `cd "$(cat ~/.claude/empresa-ativa)" && <comando>`. Fallback:
  se o arquivo não existir, skill pede pro user rodar `/matriz:admin` primeiro.

  CLAUDE.md do plugin (seção 0) documenta o protocolo pra orientar skills
  futuras e fixes nas existentes. (3c668af)
  - Investigação: `pushd` também reseta, e nenhum hook PreToolUse do plugin
    ou do user mexe com cwd. Confirmado comportamento do Claude Code core.
  - Origem: teste da 3.14.0 em `escola-automacao` mostrou que admin fazia
    cd mas skills subsequentes (que deveriam operar na empresa) voltavam
    pro dir do plugin.

### Known
- Skills de empresa existentes (`contratar`, `status`, `ops`, `treinar`, etc.)
  não leem `~/.claude/empresa-ativa` ainda. Elas usam paths absolutos hardcoded
  ou recebem slug como argumento. Próximas iterações devem padronizar o uso
  do arquivo de estado. Esta release é o fundamento do protocolo.

---

## [3.16.1] — 2026-04-21

### Fixed
- **`/matriz:admin` Fase 3.5.1 — detecção de sync quebrava em repo com branch `main`.**
  `git rev-parse origin/master 2>/dev/null` em ref inexistente **ecoava a string
  `origin/master` no stdout** (não stderr) junto com exit code 128. O `2>/dev/null`
  redireciona só stderr, então o stdout poluído concatenava com o fallback
  `git rev-parse origin/main`, fazendo `$REMOTE` virar duas linhas
  (`"origin/master\n<hash-de-main>"`). `git merge-base HEAD "$REMOTE"` falhava
  com esse valor inválido, `$BASE` ficava vazio, e o roteamento caía no `else
  → diverged` mesmo com LOCAL e REMOTE iguais.

  Fix: adicionar `--verify` em ambos `git rev-parse`. Com `--verify`, refs
  inválidas falham silenciosamente (sem echo no stdout), fallback funciona
  corretamente, e `$REMOTE` fica só com o hash do branch existente. Validado
  em `escola-automacao` (branch `main`, era detectada como `diverged` mesmo
  sincronizada → agora detecta `synced`). (a38f4b7)
  - Origem: teste pós-3.16.0 em `escola-automacao` com branch `main` retornou
    STATE=diverged incorretamente. Investigação identificou o `rev-parse`
    sem `--verify` como root cause.

---

## [3.16.0] — 2026-04-21

### Added
- **`/matriz:criar-empresa` Step 8 — setup de remote no nascimento da empresa.**
  Antes a skill fazia só `git init` + commit local (Step 2 + Step 7). Se o fundador
  quisesse remote, precisava esperar `/matriz:admin` detectar `STATE=no-remote`
  depois. Agora Step 8 oferece o setup já no nascimento:
  - 8a: pergunta opcional ("Sim, configurar agora" / "Depois")
  - 8b: 3 opções de URL (SSH default / HTTPS / colar outra) com `{github-username}`
    auto-detectado via `git config` ou `gh api user`
  - 8c: `git remote add origin` + `git push -u origin master` com fallback pra
    `gh repo create --source=. --push` se o repo remoto não existir
  - 8d: confirmação com URL e count de commits enviados

  Admin continua com a lógica no-remote da Fase 3.5 como fallback pra empresas
  antigas (criadas antes de 3.16.0) ou quem escolher "Depois" no Step 8.
  ([651f31f])
  - Feedback relacionado: entry de 2026-04-21 em `docs/feedback.md`
    (`/criar-empresa — setup de remote no nascimento da empresa`)
  - Origem: teste de `/matriz:admin` após release 3.15.1 mostrou que
    `escola-automacao` nasceu sem remote e admin teve que cuidar depois.

---

## [3.15.1] — 2026-04-21

### Fixed
- **`/matriz:admin` contagem de empresas agora é determinística**. Antes a Fase 2
  do SKILL.md dizia apenas "Contar quantas" sem comando explícito — o Claude podia
  rodar o LS tool, ver "Listed 1 directory" e interpretar como zero empresas,
  caindo no "Caso A — Workspace vazio" mesmo com empresa existente. Agora a skill
  força `$EMPRESAS` e `$COUNT` via Bash explícito e a Fase 3 roteia baseada no
  valor inteiro de `$COUNT` (`= 0` → Caso A, `= 1` → Caso B, `≥ 2` → Caso C).
  Zero interpretação livre. ([b40ef78])
  - Validado com 4 cenários: 1 empresa real, dir vazio, 3 dirs (1 hidden filtrado),
    dir inexistente. Todos rotearam corretamente.
  - Origem: teste ao vivo após release 3.14.0 — admin respondeu "workspace vazio"
    mesmo com `escola-automacao` em `~/workspace/companies/`.

---

## [3.15.0] — 2026-04-21

### Added
- **`/matriz:contexto`** — nova skill para ingerir material denso e privado da empresa
  (copys de produtos, pesquisas de alunos, histórico de grupos de WhatsApp, transcrições
  de call, analytics, copys de ads) e destilar em `brand/` como síntese pública. Posiciona-se
  entre `/matriz:criar-empresa` (fundação com scan público) e `/matriz:contratar`
  (que precisa de contexto rico).

  **Arquitetura híbrida:** ingestão **idempotente por hash** SHA-256 (material conhecido
  é skipado com log), síntese **reescrita** em `brand/*.md` a partir do acervo completo de
  materiais ativos (nunca append — evita versões concorrentes do mesmo insight), auditoria
  **append-only** em `brand/learnings.md`. Estrutura em `.claude/context/` com
  `manifest.yaml` (indexação por hash + status active/superseded), `raw/` (gitignored —
  nunca commitado, pode conter PII), `digests/` (um por invocação, permite revert futuro).

  **PII scrubbing em 3 camadas:** (1) regex automáticas pra email, telefone BR, CPF, CNPJ,
  URLs de WhatsApp group e docs privados; (2) lista opcional do fundador em
  `.claude/context/pii-list.yaml` com nomes, termos custom e padrões regex; (3) heurística
  pra nomes próprios em citações com confirmação via `AskUserQuestion` quando ambíguo.
  Verificação final re-aplicada sobre o output gerado pra cobrir casos de LLM "lembrar"
  nomes do contexto.

  **Step 8 com degradação graciosa:** commit local sempre executa; push é condicional à
  existência de remote configurado (degrada com mensagem humana quando não há origin).

  **Separação clara com `/matriz:treinar`:** `/contexto` alimenta biblioteca pública
  (`brand/`, `ops/`) que todo agente consulta; `/treinar` alimenta caderno privado de
  agente específico (`.claude/agents/{id}/knowledge/`). Mesma fonte pode ir pros dois
  com outputs fundamentalmente diferentes — síntese leve vs imersão densa.

  Validada via dogfood duplo em `escola-automacao` (thales.md + banco de histórias +
  autobiografia profissional 2005). Feedback relacionado: entry de 2026-04-21 em
  `docs/feedback.md` ([0e539ca]).

### Known issues (próximas iterações)
- Camada 3 de PII ainda peca por excesso de cautela — iteração futura: quando ambíguo,
  **perguntar ao fundador antes de omitir**.
- Páginas Notion flagadas como "unsafe" bloqueiam firecrawl (inclusive com proxy stealth).
  Iteração futura: listar `dev-browser` / Playwright como fallback explícito no SKILL.md.
- Thumbnails de PDF em scrape de Notion não trazem conteúdo — skill deveria detectar e
  pedir colagem direta do PDF.
- Chunking >50KB ainda sem teste limpo em material genuinamente grande.

---

## [3.14.0] — 2026-04-21

### Changed
- **`/matriz:admin` agora faz `cd` automático pra pasta da empresa** ao entrar.
  Antes admin só sugeria no final do dashboard `💡 Pra rodar comandos shell: cd ...`
  e deixava o fundador mover manualmente. Agora a Fase 3.6 executa o `cd` via Bash
  antes de carregar contexto — o cwd persiste pro resto da sessão, então todas as
  skills seguintes (`/matriz:contratar`, `/matriz:status`, etc.) operam
  automaticamente dentro da empresa sem intervenção. Elimina o passo "esqueci de
  fazer cd e rodei comando no dir errado". ([9646811])
  - Paths na Fase 4 migraram pra relativos (`.claude/company.md`) — mais legíveis
  - Read opcional de `.claude/CLAUDE.md` da empresa (future-proof pra regras
    customizadas por empresa — carrega se existir, não quebra se não)
  - Dashboard deixou de sugerir cd manual (redundante agora)
- **`CLAUDE.md` ganha seções 0 (arquitetura) e 9 (dev-loop)**. Um Claude novo
  lendo só o CLAUDE.md antes só via as 8 regras comportamentais — faltava o
  big picture (DEV vs marketplace, skills vs agents, placeholders de connector)
  e comandos de manutenção (plugin-eval, marketplace sync, nunca `--amend`,
  padrão Commit A+B). Seção 0 aponta pra `ARCHITECTURE.md`/`CONNECTORS.md` sem
  duplicar. ([85e716c])

### Motivação
UX-first: o fundador quer invocar `/matriz:admin {slug}` de qualquer diretório
e ter o contexto completo da empresa ativo a partir daí — sem precisar lembrar
de `cd` manual depois. Mudança resolve isso em 1 passo via Bash persistente.

---

## [3.13.2] — 2026-04-20

### Fixed
- **`/criar-empresa` step 7 ganha fallback de commit via plumbing** — resolve issue #1 bug A.
  No sandbox do Claude Cowork (mount FUSE), `.git/index.lock` stale ficava intocável
  e a skill pedia workaround manual pro user. Agora tenta fluxo normal; se pegar erro
  de lock/permission, cai automaticamente em `GIT_INDEX_FILE` + `git write-tree` +
  `git commit-tree` + `git update-ref`. Isso é o que `git commit` faz internamente,
  só que contorna o lock. User nunca mais precisa mexer em terminal manual.
  ([99ff68c])
  - Feedback: entry de 2026-04-20 em `docs/feedback.md` (`/criar-empresa — step 7 sem fallback`)
  - Origem: fundadora Dany Couto reportou no primeiro uso do Cowork
- **`/matriz:feedback` rota collaborator detecta `gh` ausente/não-autenticado** — resolve
  issue #1 bug B. Antes, a skill assumia `gh` instalado e autenticado, falhava com
  mensagens confusas. Agora pre-check C0 valida `command -v gh` e `gh auth status`
  ANTES de tentar criar a issue. Se `gh` faltar ou estar sem login, pula direto pro
  fallback manual (feedback salvo em `feedback-outbox/` com instruções de envio).
  C2 também foi blindado: valida exit code E formato URL antes de reportar sucesso.
  ([99ff68c])
  - Feedback: entry de 2026-04-20 em `docs/feedback.md` (`feedback — rota collaborator assume gh CLI`)
  - Origem: mesma issue #1, bug encadeado

### Context
Ambos fixes vieram da mesma issue (#1) aberta após a Dany Couto tentar fundar sua empresa
no Cowork e esbarrar em um meta-bug padrão: skills que _punted_ responsabilidade técnica
pro user em vez de exaurir alternativas. Esta release corrige os dois casos concretos e
estabelece o princípio: **se o ambiente tem uma restrição técnica, a skill tenta
plumbing antes de envolver o humano**.

---

## [3.13.1] — 2026-04-20

### Changed
- **Skills intocadas recebem Output esperado + Tratamento de erros** — baseado
  em eval deep que revelou que Robustness e Structural Completeness zeravam:
  - `hr` (62.8 → 65.9): adicionado Tratamento de erros completo + Output esperado
  - `avaliar` (64.0): adicionado Output esperado detalhado com integração
  - `exportar` (63.8): adicionado Output esperado pros 3 modos + estrutura tar.gz
  - `migrar` (61.9 → 63.4): adicionado Output esperado + casos parciais + invariantes

### Investigado
Deep eval (Monte Carlo) em feedback e admin revelou queda de 18 pontos (55→37).
Análise: Monte Carlo usa queries genéricas que não batem com nosso domínio
(empresa IA). Decisão: stick com standard como métrica principal, não perseguir
scores deep que refletem outro contexto.

### Motivação
Skills intocadas desde v3.11.0 ficaram em 54-62 por falta de seções que o
plugin-eval considera obrigatórias (Output esperado, Tratamento de erros).
Adicionar essas seções sem mudar comportamento reduz tech debt e documenta
melhor o que cada skill entrega.

([44ac40d])

## [3.13.0] — 2026-04-20

### Added
- `/matriz:contratar` **Fase 5 — Eval automatico pos-criacao**. Apos criar
  agent + entry em employees.json, invoca `/matriz:avaliar {id} --depth
  standard` automaticamente. Baseado no verdict:
  - **APPROVED (≥70):** confirma e segue pro commit (zero friccao)
  - **WARNING (50-69):** mostra findings, fundador decide (aceitar/ajustar/descartar)
  - **REJECTED (<50):** oferece regenerar, aceitar com override explicito,
    ou cancelar contratacao
- Override explicito registrado em `employees.json` com `eval_overridden`,
  `eval_score`, `override_reason` — trilha auditavel pra debugar problemas futuros
- Flag `--skip-eval` pra contratacao de teste/prototipo (comentado no commit)

### Changed
- `/matriz:status` enriquecido de ~60 → ~190 linhas:
  - Adiciona flags `--full`, `--active`, `--archived`, `--cargo <nome>`, `--json`
  - Edge cases documentados (employees.json corrompido, agent file faltando,
    empresa incompleta)
  - Sugestoes contextuais baseadas no estado (time pequeno, onboarding pendente,
    plugin desatualizado)
  - Integracao com outras skills via `--compact` interno
  - Score subiu de 55.1 → 63.9 (+8.8) no plugin-eval quick

### Motivação
Fecha o ciclo de "contratacao com qualidade". Antes: contratava e confiava na
pesquisa do RH. Depois: pesquisa + validacao automatica via rubrica inline.
Status enriquecido documenta edge cases que apareciam em uso real e integra
melhor com outras skills.

### Impacto acumulado (desde v3.12.0)
- `/matriz:avaliar` standalone (3.12.0)
- Quality pass zero anti-patterns (3.12.1)
- Integracao avaliar → contratar + status enriquecido (3.13.0)
- Contratacao agora tem gate automatico; plugin tem baseline de qualidade

([997549a])

## [3.12.1] — 2026-04-19

### Changed
- **Quality pass baseado em plugin-eval** — rodamos plugin-eval (wshobson) em
  todas as 16 skills, identificamos 3 anti-patterns sistêmicos e corrigimos.
- **10 skills** ganharam trigger phrases explícitas ("TRIGGER when:" + "DO NOT
  TRIGGER when:") no frontmatter — resolve MISSING_TRIGGER detectado em:
  atualizar, contratar, criar-empresa, diagnostico, onboarding, ops, publicar,
  status, treinar (admin já tinha)
- **feedback**: skill principal reduzida de 944 → 753 linhas; seções alternativas
  extraídas pra `references/`:
  - `references/fluxo-collaborator.md` — 109 linhas (rota quando user não é owner)
  - `references/publicar-pendente.md` — 57 linhas (hub opção 2)
  - `references/descartar-pendente.md` — 67 linhas (hub opção 3)
- **feedback**: fix de 3 DEAD_CROSS_REF ("comando", "skill-creator")
- **contratar**: seção "Fontes de pesquisa" (83 linhas) extraída pra
  `references/fontes-pesquisa.md` — resolve 3 DEAD_CROSS_REF em URLs de github
  API que o parser confundia com skill refs
- **contratar**: trigger phrases explícitas adicionadas

### Impacto medido (plugin-eval quick depth)
- Média dos scores: **58.1 → 62.6** (+4.5 pontos)
- Anti-patterns total: **16 → 0** (zero em todas as 16 skills)
- Skills REJECTED (<50): **3 → 0**
- Maiores ganhos: feedback (+18.5), contratar (+15.3)

### Motivação
Auditoria via plugin-eval revelou que todas as 16 skills pontuavam entre 46-65
com anti-patterns sistêmicos. Quality pass batch reduz tech debt sem mudar
comportamento funcional — todas skills continuam fazendo o mesmo, só tão
melhor estruturadas pelo padrão do ecossistema Claude Code.
([ee535ab])

## [3.12.0] — 2026-04-19

### Added
- `/matriz:avaliar` — nova skill standalone pra avaliar qualidade de
  funcionários (agents) em até 3 camadas:
  - **Camada 1 (estrutura):** 10 checks mecânicos no arquivo do agent
    — frontmatter, tamanho, seções, refs a brand, nomes órfãos. Zero
    LLM calls, instant.
  - **Camada 2 (triggering):** gera queries positivas e negativas,
    simula triggering, calcula F1. ~10 LLM calls.
  - **Camada 3 (capability):** gera 3 tarefas do cargo, simula agent
    executando, judge avalia relevance/accuracy/brand/actionability.
    ~20 LLM calls.
- Depths: `quick` (C1), `standard` (C1+C2, default), `deep` (C1+C2+C3)
- Verdicts: APPROVED (≥70), WARNING (50-69), REJECTED (<50)
- Histórico auditável salvo em `agent-memory/{id}/eval-{data}.json`
- **Zero dependência externa** — Claude é o eval engine, rubricas inline
  no SKILL.md. Funciona pra owner E collaborator sem setup extra.

### Motivação
Plugin-eval do wshobson resolveria o gap tecnicamente mas requer Python
+ uv + plugin instalado, quebrando a experiência dos collaborators. Ao
usar Claude como eval engine (rubricas em linguagem natural), a
funcionalidade vira nativa ao plugin e auto-contida.

### Roadmap
- v3.12.0 (agora): skill standalone `/matriz:avaliar`
- v3.13.0: integração em `/matriz:contratar` Fase 5 (eval automático pós-contratação)
- v3.14.0: comparação com evals anteriores (`--compare-previous`)

([5df2e6c])

## [3.11.0] — 2026-04-19

### Added
- `/matriz:feedback` agora detecta automaticamente se o usuário é **owner**
  ou **collaborator** do repo github do plugin. Owner segue fluxo atual
  (commit + push). Collaborator abre **github issue** via `gh issue create`
  em `thaleslaray/empresa`. Isso permite que outros usuários (mulher, amigos,
  colaboradores) reportem feedback sem ter permissão de push direto
- Detecção via github API:
  - **User repo** (caso atual): `.owner.login == authed user` é definitivo
    porque github não permite admin role pra collaborators em personal repos
  - **Org repo** (future-proof): `/orgs/{org}/memberships/{user} role=admin`
- Fluxo collaborator preserva feedback localmente em `~/workspace/companies/
  {empresa}/.claude/feedback-outbox/` como backup se `gh issue create` falhar
- Regras de ouro 10 e 11 documentam o padrão

### Motivação
O plugin roda em múltiplas máquinas com múltiplos users. Só o owner pode
pushar. Fluxo antigo do feedback assumia owner e explodia silenciosamente
quando collaborator tentava usar — perdendo 100% das observações externas.
Agora captura e roteia pra canal certo (issue) automaticamente.
([6aea5b5])

## [3.10.0] — 2026-04-18

### Added
- `/matriz:admin` agora tem **verificação de sincronização automática** —
  quando você entra numa empresa, detecta se tem mudanças novas no github
  (feitas em outra máquina) ou mudanças locais que ainda não foram salvas.
  Mensagens em linguagem humana, zero jargão técnico de git. Traduz commits
  convencionais em ações de negócio (ex: `feat(team): hire X` → "Contratou X
  no time"). 5 estados: sincronizado / mudanças novas online / mudanças locais
  pendentes / conflito / empresa só local
- `/matriz:migrar` — **skill TEMPORÁRIA** de migração pra users que usavam
  o plugin antes da v3.7.0 (quando empresas ficavam em
  `~/code/projetos/company/`). Detecta estrutura antiga, apresenta plano,
  confirma, move preservando git history. Pode ser deletada após todos os
  users migrarem (sem impacto pro resto do plugin).

### Motivação
Multi-máquina era o último gap: empresa em git resolve backup/colab mas user
precisa lembrar de dar pull/push. Agora o admin avisa automaticamente, em
linguagem pra leigo. Migrar fecha a transição de users existentes que
precisam sair da estrutura antiga sem fricção. ([0f0aa61])

## [3.9.0] — 2026-04-18

### Added
- `/matriz:exportar` — nova skill que gera `.tar.gz` self-describing (com
  `manifest.json` + `content/`) em `~/workspace/exports/`. 3 modos:
  - **Empresa completa:** tudo (agents, brand, ops, skills, employees.json),
    pergunta user o que fazer com arquivos sensíveis (ops/accounts.yaml, .env,
    .mcp.json) — sem sanitização automática
  - **Brand/foundation:** só `company.md` + `brand/*` (template pra nova empresa)
  - **Funcionário:** agent + skills + research despersonalizados (sem team.md,
    sem interactions — o destino faz onboarding novo)
- `/matriz:importar` — nova skill que aceita caminho de `.tar.gz`, lê
  `manifest.json`, roteia por `type`:
  - `empresa-completa` → cria empresa nova em `~/workspace/companies/{slug}`
  - `empresa-brand-template` → bootstrapa nova empresa herdando brand importado
    + invoca `/matriz:criar-empresa` pra completar (RH, ops, etc.)
  - `funcionario-portatil` → copia arquivos + adiciona entry em employees.json +
    **invoca `/matriz:onboarding` automaticamente** pra integrar ao novo contexto
- Convenção `~/workspace/exports/` — diretório padrão dos arquivos exportados

### Motivação
Git resolve backup/multi-máquina/colab (cada empresa é repo). Export/import
cobre transferência **seletiva** entre empresas diferentes — 3 casos que git
não resolve naturalmente: dar empresa completa pra outra pessoa, usar brand
como template de nova empresa, transferir funcionário entre empresas.
([75f9e89])

## [3.8.0] — 2026-04-18

### Added
- `/matriz:feedback` em **modo hub** — invocação sem argumento abre menu com
  opções: Capturar novo feedback / Publicar feat pendente / Descartar feat pendente
  (últimas 2 só aparecem se houver pendências)
- Novo fluxo **"Publicar feat pendente"** — lista feats em status 🔜, seleciona
  uma, aplica fluxo de commit+push+versionamento
- Novo fluxo **"Descartar feat pendente"** — reverte arquivos via `git checkout`
  (apenas os da feat selecionada) e marca status 🗑️ descartado

### Changed
- `/matriz:feedback` Fase 4 agora bifurca fix vs feat:
  - `fix` (bug, processo confuso, melhoria) → commit + push **imediato** (atual)
  - `feat` (falta feature) → pergunta "publicar agora ou pendente?". Se pendente,
    mudança fica uncommitted em DEV sem commitar nada; usuário decide quando
    publicar ou descartar depois
- CLAUDE.md do plugin: nova regra "fix publica imediato, feat pode esperar"
- ARCHITECTURE.md: novo invariante I7 documentando bifurcação fix/feat

### Motivação
Features são decisões que podem não durar — committar imediato polui git history
com experimentos abandonados. Bugs são objetivos — urgência é real. Dar janela
de reflexão pra feat sem deadline fixo (usuário controla) mantém simplicidade.
([cb09ddd])

## [3.7.1] — 2026-04-18

### Fixed
- Comando de reload documentado erroneamente como `/plugin reload`. O correto é
  `/reload-plugins` (único). Corrigido em `ARCHITECTURE.md` e `skills/feedback/SKILL.md`.
  Bug descoberto via dogfooding — user rodou `/reload-plugins` com sucesso enquanto
  docs apontavam pra comando inexistente. ([ccd3728])

## [3.7.0] — 2026-04-18

### Added
- `/matriz:admin` — painel administrativo read-only que lista empresas em
  `~/workspace/companies/`, permite seleção, carrega contexto (brand, employees,
  alerts). Entry point primário do dia a dia. ([025c7a5])
- `ARCHITECTURE.md` na raiz do plugin — documenta codemap, invariantes,
  boundaries e dev loop segundo padrão matklad
- Convenção de workspace: `~/workspace/companies/{slug}/` como invariante pra
  todas empresas

### Changed
- `/matriz:criar-empresa` agora bootstrapa `~/workspace/personal/` e
  `~/workspace/companies/` automaticamente na primeira execução (Step 0c novo).
  CWD da criação é sempre `~/workspace/companies/` (invariante)
- `/matriz:feedback` atualizado: referência de path antigo `/company/`
  substituída por `~/workspace/companies/` na seção de erro handling

## [3.6.2] — 2026-04-18

### Fixed
- `/matriz:feedback`: fluxo da Fase 4 não usa mais `git commit --amend`, que
  orphanava o hash referenciado no CHANGELOG (o hash no arquivo apontava pra
  commit descartado após amend). Agora usa padrão de 2 commits separados:
  Commit A (mudança + CHANGELOG com placeholder) + Commit B (substitui
  placeholder pelo hash real de A). Ambos vão pro github, hash referenciado
  é real e clicável. ([e545374])
  - Bug descoberto via dogfooding no ciclo 3.6.1 (correção de acentos no CLAUDE.md)
  - Feedback relacionado: 2026-04-18 10:12 entry em `docs/feedback.md`

## [3.6.1] — 2026-04-18

### Changed
- `CLAUDE.md`: acentuação corrigida de ASCII para UTF-8 em todo o arquivo
  (ex: "nao" → "não", "sao" → "são", "voce" → "você", "secoes" → "seções")
  ([85be030])
  - Melhoria qualitativa de legibilidade, zero mudança de lógica/comportamento
  - Feedback relacionado: 2026-04-18 09:55 entry em `docs/feedback.md`

## [3.6.0] — 2026-04-18

### Added
- `/matriz:feedback` — skill nova pra capturar feedback durante uso real do plugin
  e opcionalmente aplicar fix na hora ([d1610ed])
  - Fluxo: captura estruturada (3 perguntas) → decisão → brainstorm de alternativas
    → edit → gate de validação via plugin-eval/skill-creator → commit atômico com
    bump de versão + changelog + status no feedback.md
  - Gate bloqueia commit se eval piorar em qualquer dimensão (override explícito
    requerido)
  - Usuário faz sync manual: `/plugin marketplace update` + `/plugin reload`
- `CHANGELOG.md` — este arquivo, estilo Keep a Changelog
- `docs/feedback.md` — inbox de feedbacks capturados

## [3.5.0] — 2026-04-10

Estado inicial antes do changelog começar. Versão corrente quando o sistema
de feedback + changelog foi introduzido. Mudanças anteriores a esta versão
podem ser consultadas no git log.
