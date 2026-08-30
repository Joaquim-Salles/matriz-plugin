# Fluxo Gerencial (Head/Gerente/Diretor) — v4.0+

Para cargos de supervisão, auditoria e coordenação. Também **scorecard-first** (default v4.0+), com adaptações: o scorecard foca em skills de **AVALIAR** (decisório) em vez de **EXECUTAR** (operacional), e a pesquisa externa vai atrás de frameworks de supervisão, QA checklists, critérios de revisão e benchmarks de indústria — não de playbooks de execução.

Pesquisa profunda continua necessária porque não existem skills prontas de "gerente de X" no marketplace — o conhecimento supervisório é customizado pro contexto da empresa.

**Pre-req operacional:** `brand/` rico. Pra gerentes isso é ainda mais crítico — supervisão sem contexto da empresa gera playbook genérico inútil. Se `brand/` estiver pobre, rode `/matriz:contexto` antes. `/contratar` é consumidor, não ingeridor.

## Por que o fluxo separado

O fluxo especialista (executor) prioriza descoberta paralela de skills existentes (marketplace tem milhares de "gestor de tráfego", "copywriter", "analista"). Para gerente, a etapa de descoberta é tipicamente vazia — **o Stage SCORE-1 retorna poucos matches**, então o peso se desloca pro Stage 3 (pesquisa externa bilingue em frameworks supervisórios) e Stage 5 (calibração bidirecional com o time que ele vai gerenciar).

## Ordem de execução

```
Stage PRE — Verifica pre-reqs (empresa ativa, cargo válido, time existente)
     |
     v
Stage SCORE-0 — Scorecard Inference (adaptado pra gerente)
     |  Foco: skills de AVALIAR, não EXECUTAR
     |  Cruza: domain (supervisão) + brand + time atual + prompt
     v
Stage SCORE-1 — Descoberta paralela (mesmo do especialista)
     |  Tipicamente retorna poucos matches — ok, normal pra gerente
     v
Stage SCORE-2 — Apresenta herança (se houver)
     v
⛔ GATE INVIOLÁVEL — marker ~/.claude/.contratar-stages-active
     |
     v
Stage 3 — Pesquisa externa profunda nos gaps + nicho
     |  Paralelo: (a) frameworks de supervisão; (b) benchmarks de indústria
     |  Motor: /pesquisa -f bilingue EN+PT-BR
     v
Pergunta de ênfase ao fundador
     |
     v
Apresentar candidato
     |
     v
Stage 4 — Validação estratégica (frameworks + constraints)
     v
⛔ GATE — remove marker
     v
Stage 5 — Criar arquivos (calibração bidirecional com o time)
```

## Stage PRE — Pre-reqs

**Passo 1: Checks mecânicos básicos**

Verificar (use `empresa_ativa_get` — helper inline documentado em `skills/admin/SKILL.md` seção "Helper de empresa ativa"; cole o snippet no início do bloco Bash):
- `empresa_ativa_get` retorna path válido
- `.claude/company.md` existe
- `.claude/brand/` existe e tem conteúdo
- `.claude/employees.json` existe E tem ≥2 funcionários (gerente sem time pra gerenciar = red flag, confirmar com fundador)
- Cargo passado como argumento não é vazio

Se faltar: instruir user e abortar.

**Passo 2: Brand readiness check (v4.2.1+)**

Idêntico ao fluxo-especialista (ver `fluxo-especialista.md` Stage PRE Passo 2). Rodar:

```bash
python3 ${CLAUDE_PLUGIN_ROOT}/skills/contratar/scripts/check-brand-readiness.py --markdown
```

Bifurcação pronto / quase / raso + AskUserQuestion — idêntico ao especialista.

**Diferença pro gerente:** se status = quase e o pilar faltando é `team.md` (time humano), **mais crítico ainda pra gerente** (ele precisa saber quem vai reportar a ele). Mostrar label reforçado no AskUserQuestion:
```
Brand/ cobre 3/4 pilares, mas `team.md` está raso.
Pra gerente, saber o time humano real é crítico — sem isso o novo hire
vai inventar colegas que não existem.
```

## Stage SCORE-0 — Scorecard Inference (adaptado pra gerente)

**Passo 1: rodar script mecânico** (mesmo do fluxo especialista). Inline o helper `empresa_ativa_get` (ver `skills/admin/SKILL.md`) antes deste bloco:

```bash
cd "$(empresa_ativa_get)"
python3 ${CLAUDE_PLUGIN_ROOT}/skills/contratar/scripts/scorecard-inference.py \
  --cargo "{cargo}" \
  --prompt "{texto do user}" \
  --manager \
  --yaml
```

O script Python usa `_session_helper.py` internamente — não precisa exportar `EMPRESA_SESSION_KEY`.

Flag `--manager` (a adicionar se ainda não existe) ajusta o template YAML pra campos de supervisão. Se flag indisponível, LLM adapta manualmente os slots.

**Passo 2: LLM completa slots com adaptação gerencial**

Preencher `[INFER_LLM]` com foco em decisório:

- `core_skills`: skills de **AVALIAR**, não executar. Ex: pra head de mídia paga:
  - Definir budget allocation entre canais (NÃO: rodar o ads manager)
  - Critérios de performance review dos media buyers (NÃO: otimizar campanha)
  - QA checklist de trafego (thresholds ROAS, frequency, hook rate)
  - Estratégia de teste (matriz de criativos, hipóteses)
  - Quando escalar pra fundador vs decidir sozinho

- `filtered_by_context`: mesmo do especialista (regime, stack, porte, nicho)

- `priority_items_from_brand`: aspectos supervisórios específicos do contexto. Ex: "Meta Ads pago via cartão PF" → prioridade CRÍTICA "definir processo de reconciliação cartão + reembolso mensal"

- `gaps_vs_team`: cruze com time existente. Identifique:
  - Quem o gerente vai gerenciar diretamente (reports_to reverso)
  - O que cada report tem no SKILL.md que o gerente precisa AVALIAR
  - Que domínio/decisão está hoje no fundador que pode ser transferido pro gerente

- `confidence`: mesma escala

- `questions_for_founder`: trade-offs específicos de gerente:
  - "Gerente deve decidir budget sozinho ou escalar pra você sempre? Qual threshold?"
  - "QA: revisa 100% do trabalho dos reports ou sampling?"
  - "Foco principal é crescimento, eficiência ou compliance?"

**Passo 3: Apresentar ao fundador via AskUserQuestion** ⛔ **INVIOLÁVEL — mesmo em auto mode.** Ver SKILL.md seção "Human-in-the-loop inviolável".

Mesmo formato do especialista. Incluir explicitamente: "Este é um cargo gerencial — o conhecimento embutido foca em AVALIAR, não executar. Os reports continuam fazendo a execução."

## Stage SCORE-1 — Descoberta paralela

Mesmo mecanismo do fluxo especialista (5 subagents em paralelo, v4.2.0+):
- local-skills-scanner
- github-canonical-scanner
- registries-scanner
- scorecard-filter-aggregator
- **mcps-scanner** (NOVO v4.2.0) — MCPs locais + curated catalog

**Expectativa:** pra cargos gerenciais, tipicamente 0-3 matches fortes em skills. Marketplace tem muita skill de executor, pouca de gerente. Isso é OK — o peso da contratação se desloca pro Stage 3.

MCPs são exceção: gerente consome dashboards/reports operados pelos reports dele, então MCPs relevantes pro gerente são os que **emitem relatórios** (BCB pra contexto macro, analytics, finance) mais que operacionais (ads, comms).

Se Stage SCORE-1 retornar 0 matches úteis em skills, informar e seguir pra Stage 3 com budget maior. MCPs sempre apresentar (mesmo que só sejam "já configurados, nenhum novo pra ativar").

## Stage SCORE-2 — Apresenta herança (HITL triplo)

⛔ **INVIOLÁVEL — mesmo em auto mode.** Ver SKILL.md seção "Human-in-the-loop inviolável".

**Mesmo formato do fluxo-especialista.md** — 3 grupos separados (Locais / Externas / MCPs) + AskUserQuestion com 3 perguntas (uma por eixo). Fundador valida cada fonte independentemente.

**Adaptação pra gerente:**
- Se locais+externas retornarem vazio: apresentar como "normal pra gerente" + focar decisão em **MCPs** (que informam o trabalho supervisório) + **frameworks Stage 3** (coração do gerente).
- Pergunta MCPs: incluir no label "Pra gerente, MCPs úteis são os que emitem dados/dashboards, não os operacionais".

## ⛔ GATE INVIOLÁVEL — antes de Stage 3

ANTES de iniciar Stage 3, executar:

```bash
touch ~/.claude/.contratar-stages-active
```

Mesmo marker do fluxo especialista — ativa o hook `block-direct-research.sh` (em `hooks/hooks.json`) que bloqueia chamadas diretas a `perplexity_research`. Pesquisa externa só via `/pesquisa -f`.

Se o fluxo abortar antes de Stage 5, remover manualmente:
```bash
rm -f ~/.claude/.contratar-stages-active
```

## Stage 3 — Pesquisa externa profunda (2 subagents em paralelo)

Dois eixos de pesquisa, rodando em paralelo:

### Subagent A — Frameworks de supervisão

```
Voce e Lia, diretora de RH.

CONTEXTO:
- Scorecard validado: .claude/research/{cargo}/scorecard.yaml
- Gaps: {lista dos items não cobertos pela herança}
- Company profile: {regime, stack, porte, nicho}

SUA UNICA TAREFA: pesquisar frameworks de supervisão pros gaps do scorecard.

Foco em AVALIAR, não executar:
- Critérios de avaliação de performance do especialista
- QA checklists (red flags que indicam trabalho ruim)
- Métricas que o gerente cobra de cada report
- Modelos de briefing/revisão/feedback
- Decision frameworks (quando escalar, quando autorizar)

Pra CADA gap, invocar:
```
Skill(skill="pesquisa", args="-f manager skills evaluation {gap} {tipo_negocio} 2025 2026 (EN+PT-BR): how to evaluate red flags checklists criteria + como avaliar sinais criterios padroes")
```

Phase Gate: benchmarks de indústria precisam ≥2 fontes independentes.
Domain filters sugeridos: harvard.edu, hbr.org, mckinsey.com, bcg.com (frameworks universais); gov.br, sebrae.com.br, rhportal.com.br (práticas BR).

**Preview antes de gravar** (CLAUDE.md §4.1): apresentar preview via `AskUserQuestion` ANTES de `Write` em frameworks-supervisao.md. Resumo: N frameworks validados, top gaps de supervisão, divergências US vs BR. Opções: Aprovar / Ver completo / Ajustar / Descartar.

SALVAR em .claude/research/{cargo}/frameworks-supervisao.md
Formato: tabela bilingue (Framework US | Equivalente BR | Divergências | Status Phase Gate).
```

### Subagent B — Benchmarks de indústria

```
Voce e Lia, diretora de RH.

{MESMO CONTEXTO}

SUA UNICA TAREFA: coletar benchmarks de indústria pro nicho.

Foco no que o gerente precisa COBRAR dos reports:
- Benchmarks de performance (ROAS, CAC, LTV, conversion rates, etc)
- Faixas de normalidade por tipo de empresa/porte/nicho
- Thresholds que indicam "abaixo da média" vs "ótimo"
- Regulamentação local (BR) que afeta o domínio

Invocar:
```
Skill(skill="pesquisa", args="-f {nicho} {tipo_negocio} BR benchmarks metricas 2025 2026 (EN+PT-BR): industry benchmarks best practices + benchmarks brasileiros regulacao LGPD PROCON contexto local")
```

Pra domínios BR-heavy (fiscal, trabalhista, consumidor, comunicação interna), PT-BR tem peso maior. Pra domínios universais (FP&A, estatística, ML, arquitetura), EN peso padrão.

Phase Gate: números concretos (ex: "ROAS típico 2.5x-4.0x pra infoproduto tripwire BR") precisam ≥2 fontes.

**Preview antes de gravar** (CLAUDE.md §4.1): apresentar preview via `AskUserQuestion` ANTES de `Write`. Resumo: métricas-chave, faixas de normalidade, thresholds. Opções padrão.

SALVAR em .claude/research/{cargo}/benchmarks-industria.md

**Markers de conclusão obrigatórios** (v4.1.1+). Gerente tem fluxo de pesquisa condensado (Subagents A+B do Stage 3 + Stage 4 validação). Ao terminar AMBOS os Subagents A+B, criar marker SCORE-1 (cobre a parte de descoberta + benchmarks) + marker Stage 3 (cobre frameworks-supervisão):

```bash
touch ~/.claude/.contratar-stage-score-1-done
touch ~/.claude/.contratar-stage-3-done
```

Stage 4 (validação estratégica) cria seu próprio marker ao final. Hook bloqueia Stage 5 sem os 3.
Formato: tabela (Métrica | Benchmark | Fonte EN | Fonte BR | Divergência).
```

**Validação:** verificar que ambos os arquivos foram criados e têm conteúdo real (não só placeholders).

## Pergunta de ênfase

⛔ **INVIOLÁVEL — mesmo em auto mode.** Ver SKILL.md seção "Human-in-the-loop inviolável".

Após Stage 3, perguntar ao fundador via AskUserQuestion:

"Tem algo que esse {cargo} deve priorizar ACIMA DE TUDO? Ex: QA/auditoria rigorosa, crescimento/experimentação, ou equilibrado?"

A resposta vira REGRA INVIOLÁVEL no SKILL.md — não filtro. O SKILL.md recebe TODA a pesquisa independente da ênfase; a ênfase decide só qual regra vai no topo.

## Apresentar candidato ao fundador

⛔ **INVIOLÁVEL — mesmo em auto mode.** Stage 5 (criar arquivos) NÃO pode rodar sem aprovação explícita. Ver SKILL.md seção "Human-in-the-loop inviolável".

**Barreira mecânica (v4.0.3+):** hook `block-skip-hitl.sh` bloqueia writes em `.claude/skills/` e `.claude/agents/` até o marker `~/.claude/.contratar-candidate-approved` ser criado. Marker é criado SÓ após fundador responder "Aprovar" no AskUserQuestion abaixo (ver `fluxo-especialista.md` seção "Apresentar candidato" pra detalhes).

Consolidar scorecard + herança + frameworks-supervisão + benchmarks-industria e apresentar via AskUserQuestion:

```
CANDIDATO: {nome} — {cargo gerencial}
- Cobre (decisório): {competências de supervisão}
- Reports diretos: {lista de funcionários que vão reportar}
- Ênfase: {escolhida} (regra inviolável)
- Conhecimento embutido: {resumo frameworks + benchmarks}
- Tier: {tier} | Reports to: fundador
- Personalidade: {3-5 traits}

Aprova? Quer ajustar?
```

Opções: "Aprovar" | "Ajustar" | "Cancelar". Se ajustar → aplicar e re-apresentar. Se cancelar → encerrar (pesquisa fica em `.claude/research/` pra reuso). Se aprovar → Stage 4.

## Stage 4 — Validação estratégica

Mesma estrutura do Stage 4 do fluxo especialista (ver `fluxo-especialista.md` seção "Stage 4"), com duas diferenças:

1. **Foco em frameworks supervisórios** (não playbooks de execução). Validar se critérios de avaliação + benchmarks de indústria são atuais.
2. **Ler** `frameworks-supervisao.md` + `benchmarks-industria.md` em vez de scans de execução.

Salvar em:
- `.claude/research/{cargo}/validacao-estrategica.md`
- `.claude/research/{cargo}/constraints-plataforma.md` (constraints que o gerente precisa conhecer pra cobrar compliance)

Apresentar validação ao fundador antes de Stage 5.

**Marker de conclusão obrigatório** (v4.1.1+):

```bash
touch ~/.claude/.contratar-stage-4-done
```

## ⛔ GATE — saída de Stage 4

```bash
rm -f ~/.claude/.contratar-stages-active
```

**NÃO** remover `~/.claude/.contratar-candidate-approved` aqui — esse marker só é removido no Cleanup final do Stage 5 (ver `fluxo-especialista.md`).

## Stage 5 — Criar arquivos

Mesma estrutura do Stage 5 do fluxo especialista (ver `fluxo-especialista.md` seção "Stage 5 — Criar arquivos"):

- Calibração de profundidade BIDIRECIONAL com todos os colegas
- 6 seções obrigatórias no SKILL.md (Constraints | Operacional | Estratégico | Fluxo | Colaboração | Checklist)
- references/ com progressive disclosure
- agent.md com hook SubagentStop
- Entry em employees.json
- first-tasks.md com gaps inconclusivos + auditorias retroativas
- onboarding-checklist.json

**Diferenças específicas do gerente:**

1. **Calibração com reports diretos:** gerente tem como colegas DIRETOS os reports dele. Aplicar Cenário A (ambos PRIMARY no mesmo core) quando o report executa o que o gerente avalia — gerente recebe decisório, report mantém operacional+mecânico.

2. **Seção 2 (Operacional) é mais leve:** gerente não opera ferramentas diretamente (ou opera menos). Pode conter: dashboards que consulta, relatórios que recebe dos reports, ferramentas de aprovação/delegação. NÃO duplicar ferramentas que os reports operam.

3. **Seção 3 (Estratégico) é mais densa:** frameworks de supervisão + benchmarks + critérios de decisão vão aqui. Cada framework com status (Phase Gate validou? ≥2 fontes?).

4. **Seção 4 (Fluxo):** STEP 0 lê ops/ relevantes + agent-memory dos reports (onde mora o estado que ele supervisiona). STEP FINAL atualiza decisões/aprovações registradas em ops/.

5. **Seção 5 (Colaboração):** tabela com CADA report — o que o gerente cobra, o que delega, threshold pra escalar.

6. **Seção 6 (Checklist):** items extraídos dos frameworks de QA. Gerente NÃO entrega direto ao cliente — entrega é sempre via reports. Checklist vira "antes de aprovar trabalho do {report}, checar X".

## Cleanup final (obrigatório)

Após arquivos criados + commit + push, remover TODOS os markers:

```bash
rm -f ~/.claude/.contratar-candidate-approved \
      ~/.claude/.contratar-stage-score-1-done \
      ~/.claude/.contratar-stage-3-done \
      ~/.claude/.contratar-stage-4-done
```

Ver `fluxo-especialista.md` seção "Cleanup final" pra racional completa. Cleanup é parte do Stage 5.

## Confirmar

```
{Nome} contratado(a) como {cargo gerencial}!

Reports diretos: {lista}
Status: onboarding (frameworks ainda não calibrados com casos reais)
Próximo passo: /onboarding {id}
```

Gerente NÃO está pronto pra trabalho real até passar pelo `/onboarding` — ele precisa calibrar os frameworks contra casos concretos da empresa.
