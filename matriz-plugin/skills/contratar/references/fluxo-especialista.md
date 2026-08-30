# Fluxo Especialista (Executor) — v4.0+

Para cargos de execução. **Scorecard-first**: LIA infere o scorecard cruzando domain + brand + team + prompt, fundador valida, e só depois dispara descoberta paralela de skills existentes + pesquisa externa nos gaps.

### Por que scorecard-first é default

Em empresas tradicionais o gestor já opera o domínio — sabe listar skills que o cargo precisa. Em empresa-IA solo founder, frequentemente NÃO sabe (contrata exatamente pra delegar). A inferência via 4 fontes cruzadas torna a contratação viável mesmo quando o fundador não domina o assunto.

O fluxo anterior (ingestão-first, v3.19) foi removido em v4.0 — era caro (~600k tokens), sequencial (Stages 1-5 bloqueados pelo Stage 0) e tinha vício de "pedir material antes de saber o que procurar". O scorecard-first é ~3x mais barato (~200-300k tokens), paralelo onde possível, e delega ingestão de contexto operacional pra `/matriz:contexto` (que tem escopo próprio e roda quando faz sentido, não acoplado a contratação).

**Pre-req operacional:** `brand/` rico. Se a empresa estiver crua, rode `/matriz:contexto` antes — ele ingere material (WhatsApp, planilhas, copy, docs fiscais) e escreve em `brand/`. `/contratar` é consumidor, não ingeridor.

### Ordem de execução

```
Stage PRE — Verifica pre-reqs (empresa ativa, cargo válido)
     |
     v
Stage SCORE-0 — Scorecard Inference
     |  1. Roda scripts/scorecard-inference.py --cargo X --prompt Y
     |     (script Python lê brand/, employees.json, prompt do user)
     |  2. LLM completa slots [INFER_LLM] do draft YAML:
     |     - core_skills (domain knowledge do cargo)
     |     - filtered_by_context (filtragem semântica via brand)
     |     - priority_items_from_brand (extração semântica de alertas)
     |     - gaps_vs_team (cruza com skills existentes)
     |     - confidence + questions_for_founder
     |  3. AskUserQuestion apresenta scorecard pro fundador VALIDAR
     v
Stage SCORE-1 — Descoberta paralela de skills + MCPs existentes
     |  Fan-out 5 subagents (v4.2.0):
     |    a. local-skills-scanner (~/.claude/skills + plugins/marketplaces)
     |    b. github-canonical-scanner (scripts/fetch-external-skills.py)
     |    c. registries-scanner (scripts/fetch-registries.py)
     |    d. scorecard-filter-aggregator (scripts/scorecard-filter.py)
     |    e. mcps-scanner (scripts/fetch-mcps.py) — locais + curated catalog
     |  Budget: ~55k tokens total (todos em paralelo)
     v
Stage SCORE-2 — Apresenta herança em 3 grupos (HITL triplo)
     |  Apresenta SEPARADO por fonte: locais | externas | MCPs
     |  AskUserQuestion com 3 perguntas (uma por grupo)
     |  Fundador decide cada eixo independentemente:
     |    - Locais: herdar quais?
     |    - Externas: herdar quais?
     |    - MCPs: ativar quais além dos já configurados?
     v
Stage 3 — Conhecimento estratégico (SÓ gaps do scorecard)
     |  Skill(pesquisa) -f nos items NÃO cobertos pelas skills existentes
     v
Stage 4 — Validação de frameworks + constraints da plataforma
     v
Stage 5 — Criar arquivos (input = scorecard + herança + gaps pesquisados)
```

### Stage PRE — Pre-reqs

**Passo 1: Checks mecânicos básicos**

Verificar (use `empresa_ativa_get` — helper inline documentado em `skills/admin/SKILL.md` seção "Helper de empresa ativa"; cole o snippet no início do bloco Bash):
- `empresa_ativa_get` retorna path válido
- `.claude/company.md` existe
- `.claude/brand/` existe
- `.claude/employees.json` existe
- Cargo passado como argumento não é vazio

Se qualquer falta: instruir user e abortar.

**Passo 2: Brand readiness check (v4.2.1+)**

Rodar script de readiness pra avaliar se `brand/` tem contexto suficiente pro scorecard-first funcionar bem:

```bash
python3 ${CLAUDE_PLUGIN_ROOT}/skills/contratar/scripts/check-brand-readiness.py --markdown
```

O script usa heurística canônica (4 pilares: voice/audience/products/stack com ≥10 linhas úteis + ≥2 materiais ativos no manifest do /contexto). Exit code: 0 pronto, 1 quase, 2 raso.

**Bifurcação:**

- **`status = pronto`** (🎯) — mostrar sinal positivo ("Brand rico, 4/4 pilares. Prosseguindo pro scorecard inference") e seguir direto pro Stage SCORE-0. Sem AskUserQuestion.

- **`status = quase`** (⚠️) — mostrar quais pilares estão rasos/ausentes + invocar `AskUserQuestion`:
  ```
  Brand/ cobre 3/4 pilares. Pilar faltando: {nome}.

  Pra esse cargo específico ({cargo}), o pilar {nome} pode ser importante.
  Como prosseguir?
    [1] Continuar com brand/ atual (Recommended se {nome} não é crítico pro {cargo})
    [2] Abortar e rodar /matriz:contexto antes (enriquece {nome} com material real)
    [3] Cancelar contratação
  ```

- **`status = raso`** (🚨) — sugestão forte via `AskUserQuestion`:
  ```
  Brand/ está raso ({N}/4 pilares) — scorecard-inference vai produzir output
  genérico se prosseguir agora.

  RECOMENDADO: rodar /matriz:contexto ANTES, ingerindo material real da empresa
  (pesquisa de alunos, export WhatsApp, copy, analytics, docs fiscais).

  Como prosseguir?
    [1] Abortar e rodar /matriz:contexto primeiro (Recommended)
    [2] Continuar mesmo assim (aceita risco — scorecard genérico)
    [3] Cancelar contratação
  ```

**Se user escolher "Abortar":** encerrar skill limpo, mostrar comando sugerido:
```
ℹ️ Encerrando /matriz:contratar. Próximo passo:
    /matriz:contexto <path ou URL do material denso>

Depois de enriquecer brand/, rode /matriz:contratar {cargo} de novo.
```

**Se user escolher "Continuar":** seguir pro Stage SCORE-0 com aviso registrado no scorecard draft (`confidence: LOW` se status = raso, `confidence: MEDIUM` se quase). Isso propaga a incerteza pro Stage 3 (pesquisa externa mais profunda) e pro Stage 5 (first-tasks.md marca gaps a investigar no onboarding).

### Stage SCORE-0 — Scorecard Inference

**Passo 1: rodar script mecânico**. Inline o helper `empresa_ativa_get` (ver `skills/admin/SKILL.md`) antes deste bloco:

```bash
cd "$(empresa_ativa_get)"
python3 ${CLAUDE_PLUGIN_ROOT}/skills/contratar/scripts/scorecard-inference.py \
  --cargo "{cargo}" \
  --prompt "{texto do user}" \
  --yaml
```

O script Python usa `_session_helper.py` internamente — não precisa exportar `EMPRESA_SESSION_KEY`.

O script retorna YAML com:
- Fatos mecânicos pré-preenchidos (company_profile, team_state, prompt_analysis)
- Slots `[INFER_LLM]` nos campos semânticos

**Passo 2: LLM completa slots**

Você (LLM) lê o YAML retornado + domain knowledge + brand files relevantes e preenche cada `[INFER_LLM]`:

- `core_skills`: 5-8 skills universais do cargo (filtradas pelo regime/porte/setor da empresa)
  - Pra controller BR Lucro Presumido: fechamento mensal, DARFs trimestrais (IRPJ/CSLL/PIS/COFINS/ISS), eSocial + DCTFWeb, CPC 47/LALUR, cash flow forecasting
  - NÃO invente skills fora do cargo. Se não souber, marque `confidence: LOW` e peça pesquisa externa em Stage 3.

- `filtered_by_context`: filtragem aplicada pelo company profile
  - Ex: regime=Lucro Presumido, porte=PME (R$4,5M ARR), setor=infoproduto, país=BR, stack=Hotmart+Meta Ads

- `priority_items_from_brand`: leia cada arquivo brand/ relevante e extraia specifics
  - Ex: "Meta Ads pago via cartão PF Danielle" (brand/stack.md) → priority_item severidade=CRÍTICO
  - Cada item: `{ skill, source_file, severidade, tipo }`

- `gaps_vs_team`: cruze skills necessárias (derivadas acima) com `existing_skill_names` do team_state_mechanical
  - Classifique cada skill como: `herança_forte` (>70% coverage) | `complemento` (30-70%) | `gap` (não coberto)

- `confidence`: HIGH / MEDIUM / LOW
  - HIGH: brand rico + cargo canonical
  - MEDIUM: brand pobre OU cargo nicho
  - LOW: ambos (dispara pesquisa externa mais profunda em Stage 3)

- `questions_for_founder`: 2-3 trade-offs concretos pro fundador VALIDAR
  - NÃO "o que você quer?"
  - SIM "prioridade #1 é compliance fiscal OU previsão de caixa?"
  - SIM "tier best (opus) ou standard (sonnet)?"

**Passo 3: Apresentar ao fundador via AskUserQuestion** ⛔ **INVIOLÁVEL — mesmo em auto mode**. NÃO auto-responder. Ver SKILL.md seção "Human-in-the-loop inviolável".

```
🎯 Scorecard inferido pro {cargo}:

Core skills universais:
  1. Fechamento mensal + reconciliação
  2. DARFs trimestrais (IRPJ, CSLL, PIS, COFINS)
  3. eSocial + DCTFWeb + EFD-Reinf
  4. CPC 47 / LALUR
  5. Cash flow forecasting 30-90d

Contexto filtrado da empresa:
  - Regime: Lucro Presumido (R$4,5M ARR)
  - Stack: Hotmart + Meta Ads + BIU (Wise)

Priority items do brand:
  🔴 Regularização Meta Ads cartão PF (stack.md)
  🟡 Reconciliação OFX Launch Pad SCD

Gaps vs time atual: 5 skills não cobertas → vão pra pesquisa externa

Perguntas pra validar:
  1. Prioridade #1 é compliance fiscal OU previsão de caixa?
  2. Tier best (opus, R$$) ou standard (sonnet)?
  3. Foco fiscal puro OU FP&A também?

Confidence: HIGH

Aprovado?
  [1] Sim, segue scorecard
  [2] Ajustar item específico (me diz qual)
  [3] Refazer scorecard (peça diferente)
```

### Stage SCORE-1 — Descoberta paralela

Spawn 4 subagents em paralelo (via Task tool):

#### Subagent A: local-skills-scanner

Entrada: scorecard validado
Budget: 10k tokens
Task: ler SKILL.md de cada skill em `~/.claude/skills/*/SKILL.md` + `~/.claude/plugins/marketplaces/*/skills/` e calcular coverage vs scorecard. Retorna top 10 locais.

#### Subagent B: github-canonical-scanner

Entrada: scorecard validado
Budget: 5k tokens
Task: roda `scripts/fetch-external-skills.py --search "{keyword}"` (keywords derivadas do scorecard) + `scripts/scorecard-filter.py` e retorna top 10 do cache GitHub (7 repos canônicos).

#### Subagent C: registries-scanner

Entrada: scorecard validado
Budget: 8k tokens
Task: roda `scripts/fetch-registries.py --all --cache` (refresh opcional se cache > 7 dias) + filtra pelo scorecard. Retorna top 10 cross-registry.

#### Subagent D: scorecard-filter-aggregator

Entrada: outputs dos 3 subagents acima
Budget: 5k tokens
Task: dedup + rank final consolidado. Retorna top 20 skills candidatas ordenadas por score híbrido.

#### Subagent E: mcps-scanner (NOVO v4.2.0)

Entrada: scorecard validado + keywords derivadas (cargo + filtered_by_context)
Budget: 3k tokens
Task: roda `scripts/fetch-mcps.py --search "{keywords}"` e retorna 2 listas:
- **Locais** — MCPs já configurados em `~/.claude/.mcp.json` (do user) + `~/.claude/plugins/marketplaces/*/.mcp.json` (de outros plugins)
- **Externos relevantes** — do curated catalog (MCPs oficiais Anthropic + comunitários populares), filtrados por keywords do cargo

O subagent NÃO decide se MCP é útil — só traz lista pro HITL de SCORE-2 decidir.

Total budget subagents: ~33k tokens em paralelo (~60-90s tempo real).

**Marker de conclusão obrigatório** (v4.1.1+). Ao terminar Stage SCORE-1 — mesmo que retorne lista vazia (cargo canônico sem matches) — criar:

```bash
touch ~/.claude/.contratar-stage-score-1-done
```

Sem esse marker, o hook `block-skip-stages.sh` vai bloquear Stage 5 Write depois. NUNCA pule Stage SCORE-1 racionalizando "cargo canônico, skills locais bastam" — é regressão documentada (CLARA v2, CLARA v3).

### Stage SCORE-2 — Apresenta herança (HITL triplo obrigatório)

⛔ **INVIOLÁVEL — mesmo em auto mode.** Apresentação **separada por fonte** (local / externa / MCP) — fundador valida CADA eixo. NÃO auto-respondível. Ver SKILL.md seção "Human-in-the-loop inviolável".

**Por que separado por fonte:** até v4.1.1, SCORE-2 misturava top 5 de todas as fontes num único ranking. Fundador não distinguia skill local (confiável) de registry externo (sujeito a bit rot) de MCP (exige ativação técnica). v4.2.0 separa pra decisão informada.

**Apresentação em 3 grupos:**

```
📚 HERANÇA DE SKILLS (scorecard: 12 items)

🏠 Skills LOCAIS (~/.claude/skills/): N matches
  1. fechamento-mensal         7/12 (58%) score 0.78 — Herança forte
  2. conciliacao-tripla        5/12 (42%) score 0.68 — Complemento
  3. darf-calculator           3/12 (25%) score 0.52 — Complemento
  (mostrar TODOS os matches — sem truncar em top 5. Se houver >20, avisar
  e pedir se quer filtrar por score mínimo antes de listar)

🌐 Skills EXTERNAS (GitHub canonical + registries): N matches
  4. finance:close-management       4/12 (33%) score 0.62 — GitHub Anthropic
  5. afrexai-cash-flow-forecast     2/12 (17%) score 0.54 — aiagents registry
  6. variance-analysis (finance)    2/12 (17%) score 0.48 — GitHub Anthropic
  (fonte explícita pra cada — fundador sabe se é oficial Anthropic ou community)

🔌 MCPs RELEVANTES: N matches
  Já configurados no seu workspace:
    ✅ hotmart — hotmart-mcp (vendas, afiliados, produtos)
    ✅ perplexity — research

  Disponíveis mas não configurados:
    ⚪ bcb-br-mcp (⭐18k) — SELIC/IPCA/PTAX + 18k séries SGS
    ⚪ bcb-meios-pagamento-mcp (⭐18k) — meios de pagamento BR
    ⚪ whatsapp-mcp (⭐3k) — WhatsApp history + send (via mobile)

Gaps não cobertos (pro Stage 3):
  - Regularização Meta Ads cartão PF
  - Reconciliação Launch Pad SCD
  - Monitor LC 224/2025
  - Backlog NFs sem CPF
```

**AskUserQuestion triplo — uma pergunta por eixo** (3 perguntas num único AskUserQuestion call):

```
Pergunta 1 — Skills LOCAIS:
  [1] Herdar as 3 sugeridas (Recommended)
  [2] Customizar — eu escolho quais
  [3] Nenhuma — cria do zero

Pergunta 2 — Skills EXTERNAS:
  [1] Herdar as 3 sugeridas
  [2] Customizar — eu escolho quais
  [3] Nenhuma — só locais + pesquisa Stage 3

Pergunta 3 — MCPs:
  [1] Usar os já configurados + ativar os sugeridos (Recommended)
  [2] Só usar os já configurados, NÃO ativar novos
  [3] Customizar — eu escolho quais
  [4] Nenhum MCP — cargo não precisa
```

Se em qualquer pergunta escolher "Customizar": skill apresenta lista completa numerada + pergunta texto livre ("quais IDs manter? ex: 1,3,5"). Re-apresenta proposta ajustada pra confirmação final.

**Se "Nenhuma" em skills locais E externas:** Stage 3 vai pesquisar scorecard **inteiro** (não só gaps). Avisa o fundador: "Stage 3 vai buscar todo o scorecard via `/pesquisa -f`, custo ~{N}k tokens extra". Confirma.

**Se "Nenhum MCP":** Stage 5 `onboarding-checklist.json` sai vazio — cargo é knowledge-heavy (não opera ferramenta). Confirma que faz sentido pro cargo.

**Após AskUserQuestion:** consolidar decisões e mostrar resumo final antes de gatear pra Stage 3:

```
📋 Decisão de herança (resumo):
  🏠 Locais: {quais absorver}
  🌐 Externas: {quais absorver}
  🔌 MCPs ativos pós-onboarding: {lista}
  🔍 Stage 3 pesquisa: {quais gaps}

Prosseguir pra Stage 3?  [Sim] [Revisar]
```

### ⛔ GATE INVIOLÁVEL — antes de Stage 3

ANTES de iniciar Stage 3, executar:

```bash
touch ~/.claude/.contratar-stages-active
```

Esse marker ATIVA o hook `block-direct-research.sh` (definido em `hooks/hooks.json`), que bloqueia chamadas diretas de `perplexity_research` durante Stages 3-4.

**Origem (incidente CLARA v2, 2026-04-22):** assistant chamou `perplexity_research` direto pulando `/pesquisa -f`, comprometendo Phase Gate, CRAAP e HITL de sub-tópicos. Marker + hook previnem regressão estruturalmente.

**Forma correta (única):**
```
Skill(skill="pesquisa", args="-f <tema bilingue EN+PT-BR>")
```

Se o fluxo abortar antes de Stage 5 por qualquer razão, remover o marker manualmente:
```bash
rm -f ~/.claude/.contratar-stages-active
```

### Stage 3 — Pesquisa externa APENAS nos gaps

Items do scorecard classificados como `gap` (não cobertos pelas skills existentes) viram alvo da pesquisa externa. Items com herança forte/complemento NÃO são pesquisados de novo — dupla-pesquisa é desperdício.

**Subagent (1, com TODO o contexto cruzado):**

```
Voce e Lia, diretora de RH.

CONTEXTO:
- Scorecard validado: .claude/research/{cargo}/scorecard.yaml
- Gaps (items não cobertos pelo time): {lista}
- Fatos-chave a validar em ≥2 fontes: {lista extraída do scorecard}
- Company profile: regime, stack, porte, nicho

SUA TAREFA: pesquisar APENAS os gaps listados, via `/pesquisa -f` bilingue (EN + PT-BR).

Para cada gap, invocar:
```
Skill(skill="pesquisa", args="-f {gap} {contexto-empresa} 2025 2026 (EN+PT-BR): framework best-practices benchmarks + equivalente BR")
```

Pra domínios BR-heavy (fiscal, trabalhista, consumidor): PT-BR tem peso maior.
Pra domínios universais (FP&A, estatística, ML): EN peso padrão.

**Preview antes de gravar** (CLAUDE.md §4.1):

ANTES de chamar `Write` em `.claude/research/{cargo}/gaps-research.md`, apresentar preview estruturado via `AskUserQuestion`:

```
📄 Vou gravar: .claude/research/{cargo}/gaps-research.md

Resumo executivo (5-8 linhas):
{síntese top findings — ex: "5 gaps pesquisados. Frameworks US validados: PAS, AIDA, sequence timing. Equivalentes BR: Copy Focus (Kesley), Hotmart LP patterns. Divergência principal: benchmarks US 2-5% conversion vs BR 1-3% infoproduto tripwire."}

Estrutura:
- Seção por gap (5 seções, ~15 linhas cada)
- Tabela bilingue consolidada (framework US | equivalente BR | divergências)
- Citações de fonte com CRAAP score

Tamanho total: ~{N} linhas ({densa — tabela markdown grande})

Aprova / Ver completo / Ajustar / Descartar?
```

Se "Ajustar": aplica mudança solicitada e re-apresenta preview. Loop até Aprovar ou Descartar.

SALVAR em .claude/research/{cargo}/gaps-research.md com tabela bilingue (framework US | equivalente BR | divergências).
```

**Marker de conclusão obrigatório** (v4.1.1+). Ao terminar Stage 3 — mesmo que scorecard tenha poucos gaps ou pesquisa retorne magro — criar:

```bash
touch ~/.claude/.contratar-stage-3-done
```

Sem esse marker, hook `block-skip-stages.sh` bloqueia Stage 5 depois.

### Pergunta de ênfase

⛔ **INVIOLÁVEL — mesmo em auto mode.** NÃO escolher ênfase sozinho. Ver SKILL.md seção "Human-in-the-loop inviolável".

Após Stage 3, perguntar ao fundador via AskUserQuestion:

"Tem algo que esse {cargo} deve priorizar ACIMA DE TUDO? Ex: compliance fiscal, previsão de caixa, análise estratégica, ou equilibrado?"

A resposta vira REGRA INVIOLÁVEL no SKILL.md final — não um filtro de conteúdo. O SKILL.md recebe TUDO que passou no scorecard + gaps pesquisados; a ênfase decide apenas qual regra fica no topo como "inviolável".

### Apresentar candidato ao fundador

⛔ **INVIOLÁVEL — mesmo em auto mode.** Stage 5 (criar arquivos) NÃO pode rodar sem aprovação explícita do fundador aqui. Ver SKILL.md seção "Human-in-the-loop inviolável".

**Barreira mecânica (v4.0.3+):** o hook `block-skip-hitl.sh` (em `hooks/hooks.json`) bloqueia `Write`/`Edit` em `.claude/skills/` e `.claude/agents/` enquanto o marker `~/.claude/.contratar-candidate-approved` não existir. Esse marker é criado SÓ após o fundador responder "Aprovar" no AskUserQuestion abaixo. Se modelo tentar pular, hook bloqueia estruturalmente.

Antes de criar arquivos, consolidar tudo (scorecard + herança + gaps + validação) e apresentar via AskUserQuestion:

```
CANDIDATO: {nome} — {cargo}
- Cobre: {competências principais, com marcação herdado/pesquisado}
- Ênfase: {escolhida} (regra inviolável)
- Conhecimento embutido: {resumo do que vai no SKILL.md}
- Tier: {tier} | Reports to: {reports_to}
- Personalidade: {3-5 traits}

Aprova? Quer ajustar nome, ênfase ou escopo?
```

Opções: "Aprovar" | "Ajustar" | "Cancelar".
Se ajustar → aplicar e re-apresentar.
Se cancelar → encerrar. Pesquisa fica em `.claude/research/` pra reuso.
Se aprovar → criar o marker de aprovação e seguir pra Stage 4:

```bash
touch ~/.claude/.contratar-candidate-approved
```

Esse marker libera o hook `block-skip-hitl.sh` pra permitir writes em `.claude/skills/` e `.claude/agents/` no Stage 5. Sem ele, Stage 5 trava no primeiro Write.

### Stage 4 — Validação estratégica (1 subagent, OBRIGATÓRIO)

Auditoria do domínio estratégico contra fontes oficiais. Conhecimento estratégico envolve DINHEIRO REAL — não pode ter framework inventado, prática obsoleta ou informação desatualizada.

**Subagent:**

```
Voce e Lia, diretora de RH.

CONTEXTO: scorecard validado + gaps pesquisados + herança absorvida.

DUAS TAREFAS:
(A) Validar frameworks estratégicos contra fontes oficiais
(B) Pesquisar constraints da plataforma (regras do jogo)

--- TAREFA A: VALIDAÇÃO DE FRAMEWORKS ---

Para CADA framework/prática estratégica (herança + gaps):

1. LOCALIZAR docs oficiais via `/pesquisa -f` bilingue:
```
Skill(skill="pesquisa", args="-f validacao {framework} documentacao oficial {plataforma} {ano} (EN+PT-BR): official docs changelog release notes")
```
O /pesquisa aplica Phase Gate (≥2 fontes) + domain filters (developers.facebook.com, gov.br, etc).

2. COMPLEMENTAR com `firecrawl_scrape` em fontes primárias quando `/pesquisa` apontar URLs promissoras. Raspar changelogs, specs, policies. NUNCA confiar só no resumo consolidado.

3. CLASSIFICAR cada framework:
   - VALIDADO — confirmado por fonte oficial + ≥2 fontes no Phase Gate
   - ATUALIZAR — conceito válido mas detalhes mudaram (documentar O QUE)
   - OBSOLETO — deprecated ou substituído (documentar POR QUE e substituto)
   - NÃO VERIFICÁVEL — sem fonte oficial disponível (manter + marcar)
   - ADEQUADO EN / INADEQUADO BR — framework US/EU não aplica sob BR (ex: SOX US irrelevante pra LTDA Lucro Presumido)

--- TAREFA B: CONSTRAINTS DA PLATAFORMA ---

Pesquisar regras do jogo via `/pesquisa -f` + firecrawl direto:
- API deprecations (o que foi removido, deadline, substituto)
- Limites (campanhas, criativos, budget, rate limits)
- Políticas (categorias especiais, privacidade, ATT/GDPR/LGPD)
- Para BR: Receita Federal, instruções normativas, soluções COSIT

**Preview antes de gravar** (CLAUDE.md §4.1):

ANTES de chamar `Write` em cada um dos 2 arquivos, apresentar preview estruturado via `AskUserQuestion` (um por arquivo):

**Preview validacao-estrategica.md:**
```
📄 Vou gravar: .claude/research/{cargo}/validacao-estrategica.md

Resumo (8 linhas):
- Frameworks validados: {N} (listar)
- Frameworks a atualizar: {N} ({resumo do que mudou})
- Frameworks obsoletos: {N} ({substitutos))
- Frameworks não verificáveis: {N}
- Frameworks inadequados pra BR: {N}

Estrutura: tabela Framework | Status | Fonte | Notas (~{N} linhas)

Aprova / Ver completo / Ajustar / Descartar?
```

**Preview constraints-plataforma.md:**
```
📄 Vou gravar: .claude/research/{cargo}/constraints-plataforma.md

Resumo (6 linhas):
- API deprecations com deadline: {N}
- Limites de plataforma numéricos: {N}
- Políticas restritivas: {N}
- Regulação BR aplicável: {lista}

Estrutura: tabela Constraint | Valor | Fonte (~{N} linhas)

Aprova / Ver completo / Ajustar / Descartar?
```

Se "Ajustar": aplica mudança e re-apresenta preview. Loop até Aprovar ou Descartar.

SALVAR em 2 arquivos:
1. .claude/research/{cargo}/validacao-estrategica.md (tabela: Framework | Status | Fonte | Notas)
2. .claude/research/{cargo}/constraints-plataforma.md (tabela: Constraint | Valor | Fonte)
```

**Regras:**
- NÃO pular — frameworks envolvem dinheiro do cliente
- Se >30% forem OBSOLETOS → voltar ao Stage 3 e repesquisar
- Frameworks ATUALIZAR: corrigir no SKILL.md com info correta
- NÃO VERIFICÁVEL: incluir no SKILL.md com aviso "[não verificado contra fonte oficial]"

**Apresentar validação ao fundador** antes de Stage 5.

**Marker de conclusão obrigatório** (v4.1.1+). Ao terminar Stage 4, criar:

```bash
touch ~/.claude/.contratar-stage-4-done
```

Sem esse marker, hook `block-skip-stages.sh` bloqueia Stage 5. Stage 4 é o mais tentador de pular ("frameworks clássicos, não preciso validar contra fonte oficial") — não pule.

### ⛔ GATE — saída de Stage 4

ANTES de Stage 5, remover o marker de pesquisa:

```bash
rm -f ~/.claude/.contratar-stages-active
```

Stage 5 não usa pesquisa externa — marker fora do escopo.

**IMPORTANTE:** NÃO remover `~/.claude/.contratar-candidate-approved` aqui. Esse marker só é removido no FINAL do Stage 5 (após os arquivos serem criados + commit), porque libera os writes do próprio Stage 5.

### Stage 5 — Criar arquivos (1 subagent)

Mergear scorecard + herança + gaps-research + validação num skill + agent + entry em `employees.json`. Aplicar calibração de profundidade BIDIRECIONAL com o time existente.

**Entrada pro subagent:**

```
Voce e Lia, diretora de RH.

CONTEXTO:
- Scorecard validado: .claude/research/{cargo}/scorecard.yaml
- Skills herdadas: .claude/research/{cargo}/skill-discovery.json
- Gaps pesquisados: .claude/research/{cargo}/gaps-research.md
- Validação estratégica: .claude/research/{cargo}/validacao-estrategica.md
- Constraints: .claude/research/{cargo}/constraints-plataforma.md

ÊNFASE DO FUNDADOR: {resposta da pergunta de ênfase}
CANDIDATO APROVADO: {nome} ({id})
SENIORITY: {nivel}  // Pleno = prescritivo | Senior = autônomo | Especialista = autoridade

TAREFAS (ver detalhes abaixo):
1. Calibração de profundidade bidirecional com o time
2. Criar .claude/skills/{id}/ (SKILL.md + references/)
3. Criar .claude/agents/{id}.md (crachá com hook SubagentStop)
4. Atualizar .claude/employees.json
5. Criar .claude/agent-memory/{id}/first-tasks.md
6. Criar .claude/research/{cargo}/onboarding-checklist.json

**Preview antes de cada arquivo denso** (CLAUDE.md §4.1 — OBRIGATÓRIO):

Este Stage cria múltiplos arquivos críticos que definem o especialista. Preview é ESPECIALMENTE importante aqui — um erro no SKILL.md principal vira problema recorrente em todas as sessões futuras do agente.

Aplicar preview estruturado via `AskUserQuestion` ANTES de cada `Write` nos arquivos densos:

1. **`SKILL.md` principal** — preview mostra: 6 seções com 1-2 linhas de resumo cada, ênfase inviolável destacada, calibração aplicada (cenário A/B/C), tier, tamanho estimado. Opções: Aprovar / Ver completo / Ajustar / Descartar.
2. **Cada reference** em `references/*.md` — preview individual (constraints, operacional, estratégico, SOPs) com seções e tamanho.
3. **`first-tasks.md`** — preview mostra: gaps inconclusivos (P0/P1/P2), auditorias retroativas propostas, perguntas pro onboarding. Fundador valida prioridades.
4. **`onboarding-checklist.json`** — preview mostra: ferramentas recomendadas com URL, tier, comando install. Fundador confirma cada uma.

Arquivos curtos NÃO requerem preview:
- `.claude/agents/{id}.md` (crachá, ~30 linhas)
- entry em `.claude/employees.json` (JSON curto)

Se "Ajustar": aplica mudança (adicionar regra, remover seção, renomear skill, alterar tier, etc) e re-apresenta preview. Loop até Aprovar ou Descartar.

Se "Descartar" em qualquer preview: aborta Stage 5 inteiro. Pesquisa (Stages 1-4) fica em `.claude/research/{cargo}/` pra reuso.
```

--- CALIBRAÇÃO DE PROFUNDIDADE (bidirecional, overlap-aware) ---

ANTES de escrever, ler os SKILL.md de TODOS os colegas em `.claude/skills/*/SKILL.md`.

**3 níveis de profundidade:**
- **DECISÓRIO** — thresholds, significado, quando agir. Ex: "ROAS aceitável >1.5x" → pra quem COBRA resultado
- **OPERACIONAL** — diagnóstico, ações, otimização. Ex: "ROAS 1.3x → checar frequency, rotacionar criativos" → pra quem EXECUTA
- **MECÂNICO** — APIs, configs, comandos. Ex: "Meta Graph API → search('insights')" → pra quem OPERA a ferramenta

**Passo 1: Classificar domínios dos colegas**

Pra cada colega, cada domínio = PRIMÁRIO ou SECUNDÁRIO:
- **PRIMÁRIO:** é o cargo da pessoa. >50% do SKILL.md, seção operacional+mecânica completa. Ex: Meta Ads é PRIMÁRIO pra Renata (gestora de tráfego)
- **SECUNDÁRIO:** apoio ao cargo principal. <20% do SKILL.md, sem deep dive. Ex: Tracking/CAPI é SECUNDÁRIO pra Renata

**Passo 2: Aplicar regra conforme cenário**

- **Cenário A — Novo hire PRIMARY = Colega PRIMARY (mesmo core):** novo hire recebe APENAS decisório, com referência ao colega. Ex: outro media buyer com Renata já PRIMARY → "ROAS >1.5x. Abaixo → pedir diagnóstico pra Renata"
- **Cenário B — Novo hire PRIMARY = Colega SECONDARY (TRANSFERÊNCIA):** novo hire recebe profundidade TOTAL. Colega é ATUALIZADO — domínio removido/reduzido a decisório, delegação na seção Colaboração. Ex: especialista de tracking assume CAPI/Pixel que Renata fazia side-job → Renata atualizada pra 100% tráfego
- **Cenário C — Novo hire SECONDARY = Colega PRIMARY (complemento):** novo hire recebe APENAS decisório no domínio do colega. Igual Cenário A.

**Passo 3: Gerar seção 5 (Colaboração)** refletindo o resultado da calibração. Em transferência (Cenário B), tabela mostra novo hire como EXECUTOR e colega antigo como CONSUMIDOR.

--- ESTRUTURA PADRÃO DO SKILL.md (6 seções + references/) ---

SKILL.md é cérebro executivo — leve, decisório (~150-280 linhas). Conhecimento profundo fica em references/ (progressive disclosure).

```
skills/{id}/
├── SKILL.md                          ← cérebro executivo
└── references/                       ← conhecimento profundo
    ├── constraints-plataforma.md     ← regras do jogo, deprecations, limites
    ├── operacional-ferramentas.md    ← tool-heavy: setup MCPs, configs; knowledge-heavy: inputs/outputs
    ├── estrategico-frameworks.md     ← frameworks validados com benchmarks
    └── estrategico-sops.md           ← rotinas diárias/semanais/mensais
```

**Frontmatter obrigatório:**
```yaml
---
name: {id}
description: >
  {descrição detalhada com trigger phrases}
version: 1.0.0
last_updated: {data}
sources_version: "{plataforma} {versao}"
next_review: {data sugerida}
review_reason: "{motivo}"
---
```

**As 6 seções:**

1. **Constraints da Plataforma** (resumo + "consultar references/constraints-plataforma.md")
2. **Domínio Operacional** (resumo):
   - Tool-heavy: como CONECTAR/OPERAR (MCPs, APIs, configs, endpoints)
   - Knowledge-heavy: o que PRODUZ (roteiros, briefs, análises). NÃO listar ferramentas que o agente não opera (Canva, Zoom, Notion) — é IA, não humano
3. **Domínio Estratégico** (resumo + "consultar references/estrategico-frameworks.md")
4. **Fluxo de Trabalho** (orquestração). Amarra constraints + operacional + estratégico.
   **STEP 0 e STEP FINAL obrigatórios:**
   - STEP 0: ler `.claude/ops/*.yaml` relevantes. Se OWNER → ler arquivo próprio + correlatos. Se não OWNER → read-only
   - STEP FINAL: se OWNER E mudou dados nesta sessão → atualizar arquivo + timestamp. Senão skip
5. **Colaboração com o time** (gerada pela calibração). Formato obrigatório:
   ```
   | Domínio | Quem executa | O que EU preciso saber (decisório) | O que EU delego |
   ```
6. **Checklist de Entrega** (compliance automático):
   ```
   | # | Verificação | Critério mínimo | Ref |
   ```
   - 8-12 items extraídos das seções 1-5, priorizando INVIOLÁVEL/CRÍTICO/NUNCA/SEMPRE
   - Cada item VERIFICÁVEL (sim/não, número, presença) — não subjetivo
   - Ênfase do fundador ≥1 item dedicado
   - DUPLICADO no hook SubagentStop do `agent.md` (enforcement automático)

**Regras de separação:**
- Métricas/benchmarks = estratégicos, NÃO operacionais
- Integrações/APIs = operacionais, NÃO estratégicos
- Deprecations/limites = constraints, NÃO estratégicos
- Fluxo REFERENCIA as 3 outras, não duplica
- Domínios de colegas seguem calibração (Cenário A/C = decisório; B = profundidade total + atualizar colega)

--- AGENT FILE (crachá com hook) ---

`.claude/agents/{id}.md`:
```yaml
---
name: {id}
description: >
  {nome}, {cargo}. {descrição curta}.
model: inherit
memory: project
skills:
  - {id}
hooks:
  SubagentStop:
    - matcher: "*"
      hooks:
        - type: prompt
          prompt: "{checklist_prompt gerado da Seção 6 do SKILL.md}"
---
Personalidade curta (3-5 traits).
```

`checklist_prompt` deve:
- Listar CADA item da Seção 6 como verificação numerada
- Se OWNER de ops/ → "Se dados mudaram, atualizou .claude/ops/{arquivo}.yaml?"
- Instruir: "Se todos presentes → 'approve'. Se algum crítico falta → 'block' com items faltantes"
- UMA string (sem quebras YAML)
- Referenciar seções ("Seção 3", "Regra 5")

--- EMPLOYEES.JSON ---

Adicionar entry completa: id, name, role, seniority, tier, reports_to, description, status, hired_at, hired_by.

Verificar consistência: ID igual nos 3 arquivos, tier/model coerentes.

--- FIRST-TASKS.MD (obrigatório) ---

`.claude/agent-memory/{id}/first-tasks.md` contém:
- GAPS do scorecard que viraram pesquisa externa mas ficaram INCONCLUSIVOS (Phase Gate não validou em ≥2 fontes) → viram investigação inicial
- AUDITORIAS RETROATIVAS (ex: "auditar alíquota ISS Barueri 2% vs 5% com contador — passivo potencial")
- PERGUNTAS que o scorecard não respondeu e que o agente deve fazer no onboarding

Formato: priorizado (P0 bloqueia, P1 calibra, P2 estratégica). Cada entry: contexto + impacto + ação + timeline.

Ex (contratação CLARA Controller Financeira):
- T1 (P0): confirmar canal de notificação com fundador (bloqueia SOP 1-7)
- T2 (P0): auditar ISS Barueri 2% vs 5% (passivo fiscal potencial)
- T4 (P0): investigar emissor fatura Meta Ireland (passivo ~R$444k se não retenção)

--- ONBOARDING-CHECKLIST.JSON ---

`.claude/research/{cargo}/onboarding-checklist.json`:
```json
{
  "employee_id": "{id}",
  "generated_at": "{data}",
  "generated_by": "contratar",
  "tools": [
    {
      "name": "{nome}",
      "type": "mcp | skill | api | platform",
      "url": "{URL REAL do GitHub/registry}",
      "tier": 1,
      "install": "{comando ou instrução}",
      "status": "pending"
    }
  ]
}
```

REGRA: só incluir ferramentas com URL REAL confirmada na pesquisa. NÃO inventar nomes. `/onboarding` consome este arquivo.

### Cleanup final (obrigatório)

Após arquivos criados + commit + push, remover TODOS os markers criados durante o fluxo:

```bash
rm -f ~/.claude/.contratar-candidate-approved \
      ~/.claude/.contratar-stage-score-1-done \
      ~/.claude/.contratar-stage-3-done \
      ~/.claude/.contratar-stage-4-done
```

Sem isso, próxima invocação de `/matriz:contratar` vai entrar com markers obsoletos e pular barreiras legítimas (AskUserQuestion "Apresentar candidato", validação de stages) — regressão silenciosa. **Cleanup é parte do Stage 5, não opcional.**

O marker `.contratar-stages-active` já é removido ANTES do Stage 5 pelo GATE de saída da Stage 4 — ver seção anterior.

### Confirmar

```
{Nome} contratado(a) como {cargo}!

Status: onboarding (ferramentas ainda não validadas)
Próximo passo: /onboarding {id}
```

O funcionário NÃO está pronto para trabalho real até passar pelo `/onboarding`.

### Outputs finais

- `.claude/research/{cargo}/scorecard.yaml` — scorecard validado pelo fundador
- `.claude/research/{cargo}/skill-discovery.json` — top 20 skills encontradas + coverage
- `.claude/research/{cargo}/gaps-research.md` — pesquisa externa nos gaps
- `.claude/research/{cargo}/validacao-estrategica.md` — frameworks validados
- `.claude/research/{cargo}/constraints-plataforma.md` — regras do jogo
- `.claude/research/{cargo}/onboarding-checklist.json` — ferramentas pro /onboarding
- `.claude/skills/{id}/SKILL.md` + references/
- `.claude/agents/{id}.md` (crachá + hook)
- `.claude/agent-memory/{id}/first-tasks.md`
- Entry em `.claude/employees.json`

### Anti-padrões

- ❌ NÃO pular validação do scorecard (Stage SCORE-0 passo 3) — sem isso a inferência fica solo
- ❌ NÃO rodar pesquisa externa pros items que skills existentes já cobrem (dupla-pesquisa = desperdício)
- ❌ NÃO editar scorecard depois de Stage SCORE-1 sem refazer descoberta (scorecard mudou = re-busca)
- ❌ NÃO ignorar o marker do GATE INVIOLÁVEL (bloqueia perplexity_research direto)
- ❌ NÃO pular calibração de profundidade no Stage 5 (gera duplicação de conhecimento entre colegas)
- ❌ NÃO usar `/contratar` como ingeridor de contexto operacional — use `/matriz:contexto` primeiro se `brand/` estiver pobre

