# Scorecard Inference — doc de referência

**Introduzido em:** v3.21.0 (2026-04-22)
**Usado por:** `/matriz:contratar` (quando v4.0 adotar scorecard-first flow)
**Standalone utility:** `scripts/scorecard-inference.py`

## Por que existe

Origem: feedback de 2026-04-22 — o Stage 0 atual do `/contratar` (ingestão de contexto específico da empresa dentro do fluxo de contratação) inverte a lógica tradicional de hiring. No mundo real, gestor sabe o que pedir; em empresa-IA solo founder, não sabe — precisa que a IA infira baseado no contexto operacional da empresa + domain knowledge do cargo.

**Solução proposta**: antes de pesquisar mercado, a skill RH (LIA) INFERE um scorecard cruzando 4 fontes; fundador apenas VALIDA (não escreve).

## As 4 fontes da inferência

| # | Fonte | O que produz | Onde vive |
|---|---|---|---|
| 1 | **Domain knowledge do LLM** | Core skills universais do cargo ("controller faz fechamento, DARF, conciliação") | Treinamento do modelo |
| 2 | **Company profile** (brand/ + company.md) | Filtros específicos: regime tributário, porte, setor, stack, país | `.claude/brand/*.md` + `.claude/company.md` |
| 3 | **Team state** (employees.json + skills/) | Gaps vs cobertura existente | `.claude/employees.json` + `.claude/skills/*/SKILL.md` |
| 4 | **Prompt do fundador** | Ênfase explícita, constraints, prioridades | Texto livre que o user escreveu |

## Divisão mecânica vs semântica

Este design separa o que é **mecânico** (script Python lê arquivos e extrai estruturas) do que é **semântico** (LLM faz inferência baseada em conhecimento).

**Mecânico (script cuida):**
- Parse frontmatter de `company.md`
- Listar arquivos em `brand/`
- Ler `employees.json`
- Extrair SKILL.md de cada skill existente (name + description summary)
- Parsear prompt do user pra extrair keywords, priorities, constraints

**Semântico (LLM cuida no pipeline):**
- Decidir quais são as core skills do cargo
- Filtrar conhecimento universal pelo contexto BR/Lucro Presumido/porte
- Extrair priority items dos brand files (exige compreender significado, não só extrair strings)
- Classificar cada skill necessária como "herança forte / complemento / gap"
- Estimar confidence do scorecard
- Formular trade-offs concretos pro fundador validar

## Output — schema do draft

```yaml
meta:
  cargo: controller
  cargo_slug: controller
  timestamp: 2026-04-22T15:20:15
  inference_version: 3.21.0

sources_read:
  brand_files: [stack.md, audience.md, ...]
  employees_count: 2
  skills_count: 1
  prompt_provided: true

company_profile_mechanical:
  company.name: Escola de Automação
  company.sector: Educação em IA
  company.slug: escola-automacao
  brand_files_found: [...]
  platforms_detected: [Hotmart, Meta Ads, ...]

team_state_mechanical:
  current_agents: [{id, name, role, tier, status}, ...]
  existing_skill_names: [rh, controller, ...]

prompt_analysis_mechanical:
  raw: "preciso de controller que..."
  keywords: [controller, fechamento, fiscal, ...]
  priorities: [fiscal]
  constraints: [não precisa FP&A pesado]

scorecard_draft:
  _instructions: "Slots [INFER_LLM] devem ser completados pelo LLM..."
  core_skills: [INFER_LLM]
  core_skills_instructions: "LLM: liste 5-8 core skills..."
  filtered_by_context: [INFER_LLM]
  filtered_by_context_instructions: "..."
  priority_items_from_brand: [INFER_LLM]
  priority_items_instructions: "..."
  gaps_vs_team: [INFER_LLM]
  gaps_vs_team_instructions: "..."
  confidence: [INFER_LLM]
  questions_for_founder: [INFER_LLM]
```

## Uso standalone

Pra testar a parte mecânica sem rodar `/contratar` inteiro:

```bash
# Mínimo (só cargo)
python3 scripts/scorecard-inference.py --cargo controller

# Com prompt do fundador
python3 scripts/scorecard-inference.py \
  --cargo controller \
  --prompt "preciso fechamento mensal, foco fiscal, não FP&A pesado"

# YAML em vez de JSON (requer pyyaml)
python3 scripts/scorecard-inference.py --cargo copywriter --yaml

# Verbose (debug em stderr)
python3 scripts/scorecard-inference.py --cargo controller --verbose

# Empresa específica (sobrescreve a empresa ativa resolvida via _session_helper.py)
python3 scripts/scorecard-inference.py \
  --cargo controller \
  --empresa ~/workspace/companies/outra-empresa
```

## Uso no pipeline `/contratar` (quando v4.0 adotar)

Integração esperada:

```python
# 1. Script gera draft mecânico
draft = run_script("scorecard-inference.py --cargo X --prompt Y")

# 2. LLM (main session ou subagent) completa slots [INFER_LLM]
scorecard_complete = llm_fill_slots(draft)

# 3. AskUserQuestion apresenta scorecard pro fundador VALIDAR
final_scorecard = user_validate(scorecard_complete)

# 4. final_scorecard alimenta subagents de busca de skills
# (subagent #4 external-registries-scanner, etc)
```

## Relação com `/contexto`

`scorecard-inference.py` LÊ `brand/*.md` como input. Esses arquivos são produzidos/enriquecidos por `/matriz:contexto` (que ingere material bruto e destila em brand/).

**Logo: rodar `/contexto` antes de `/contratar` enriquece a camada 2 do scorecard.**

Sem `/contexto` rodado: `brand/` tende a ser raso (só o que `/criar-empresa` gerou via scan público). Scorecard fica com `platforms_detected` curto, poucos `priority_items` inferíveis.

Com `/contexto` rodado: `brand/` fica rico (WhatsApp ingerido, copys analisados, stacks mapeados). Scorecard ganha specifics do tipo "regularizar Meta Ads cartão PF", "reconciliação Launch Pad SCD".

## Limitações conhecidas

1. **`platforms_detected` regex é frágil** — pega strings que parecem nomes de plataforma mas também pega ruído ("Dono operacional (humano)", "confirmado"). LLM no pipeline vai filtrar isso, mas idealmente script deveria ser mais preciso.

2. **`priorities` e `constraints` patterns** são básicos (regex simples). Prompt complexo em estrutura pode escapar. LLM complementa.

3. **Não lê `ops/alerts.yaml`** — alertas operacionais ativos (ex: alerta Meta PF Danielle) não entram no scorecard mecânico. LLM teria que ler separado. Expansão futura: adicionar extração de `ops/alerts.yaml`.

4. **Não detecta cargo regulado** — não sabe que "controller" no Brasil requer CRC, "médico" requer CRM, etc. LLM faria essa inferência a partir do nome do cargo.

5. **Sem cache de scorecard** — cada run re-parseia tudo. Rápido pra 1 empresa (sub-segundo), mas pensando em N contratações com mesmo cargo em empresas diferentes, cache seria ~valoroso. Expansão futura.

## Próximas iterações planejadas

- **v3.22**: expansão de fontes externas (aiskillstore + agentskill + aiagentsdirectory)
- **v3.23**: refactor fluxo-especialista + SKILL.md pra invocar scorecard-inference
- **v4.0**: remove Stage 0 atual, fluxo-gerencial refatorado, CLAUDE.md §6.5 atualizado (major bump, breaking change)
