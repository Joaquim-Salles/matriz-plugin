# Hiring Pipeline — Detalhamento dos 7 Gates

## Indice

1. [Gate 1: Briefing](#gate-1-briefing) — cargo, contexto, nivel, executor vs gerente
2. [Gate 2: Pesquisa de mercado](#gate-2-pesquisa-de-mercado) — 3 etapas, 20-30 buscas, queries em ingles
3. [Gate 3: Scorecard](#gate-3-scorecard-de-competencias) — 4-6 competencias com peso
4. [Gate 4: Candidatos](#gate-4-candidatos-avaliados) — 2-3 perfis pontuados
5. [Gate 5: Aprovacao](#gate-5-aprovacao-do-fundador) — fundador confirma
6. [Gate 6: Criacao](#gate-6-criacao-com-qualidade) — SKILL.md + agent + employees.json
7. [Gate 7: Registro](#gate-7-registro-e-report) — consistencia + report

## Gate 1: Briefing
**Criterio de saida:** Fundador passou cargo, contexto, nivel E tipo (executor vs gerente).

Ler `.claude/brand/voice.md` se existir — alinhar candidatos com a voz e posicionamento da marca.
Ler `.claude/employees.json`:
- Se existir alguem com specialty similar e status "hired": informar fundador que ja tem
- Se existir com status "onboarding": informar que ja tem mas ainda nao foi aprovado — oferecer completar onboarding
- Se existir com status "fired": perguntar ao fundador se recontrata ou cria novo
- Se nao existir: prosseguir

Se o briefing for vago (ex: "preciso de alguem de marketing"), perguntar:
- Qual a especialidade exata?
- Para qual projeto/contexto?
- Que nivel de senioridade?
- **Executor ou gerente?** (faz o trabalho vs delega e revisa)
- Se gerente: quantos subordinados? Quais especialidades?

**Nao avancar ate ter as 5 informacoes.**

### Executor vs Gerente — impacto no pipeline

| Aspecto | Executor | Gerente |
|---------|----------|---------|
| Seniority tipico | pleno/senior | gerente/diretor |
| Tier | standard (sonnet) | best (opus) |
| SKILL.md foco | Deep em execucao | Amplo em supervisao |
| Pesquisa (Gate 2) | Tools, APIs, setup, frameworks de execucao | Delegacao, QA, visao por especialidade |
| Scorecard (Gate 3) | Competencias de fazer | Competencias de avaliar e coordenar |
| reports_to | gerente ou fundador | fundador |
| Quem reporta a ele | ninguem | especialistas |

O tipo (executor/gerente) deve ser passado no contexto compartilhado e influenciar
TODAS as etapas subsequentes — pesquisa, scorecard, candidatos e criacao de arquivos.

## Gate 2: Pesquisa de mercado
**Criterio de saida:** Pesquisa em 3 etapas + notas consolidadas.

Pesquisa e GLOBAL. Queries em INGLES (mercado global e maior e mais documentado).
SEMPRE incluir ano atual e anterior (ex: "2025 2026").

**Ferramentas e quando usar cada:**
- `perplexity_research` — deep research multi-fonte (~60s). A mais poderosa. Ideal para Etapa 1 (visao geral do cargo) e pesquisas que precisam de muitas fontes.
- `perplexity_reason` — analise profunda com raciocinio. Tratar a query como **project brief** (goal + context + scope + structure). Ideal para Etapa 2 (deep dive por skill).
- `perplexity_search` — fatos rapidos, drill-down pontual. Formato **intent-first** (comecar com verbo: "Compare", "Analyze", "List"). Ideal para Etapa 3 e complementos.

**Regras de query:**
1. Uma tarefa por query — nao misturar identificacao com analise profunda
2. Intent-first — comecar com verbo de intencao ("Research", "Compare", "Analyze", "List")
3. Constraints explicitas — ano, profundidade, formato de output esperado
4. Research = project brief — nao pergunta simples, e um briefing com goal/context/deliverable
5. Search = drill-down — depois do research dar o mapa geral, search aprofunda pontos especificos

**Fallback de perplexity_reason:**
Se `perplexity_reason` falhar (timeout, erro), tentar de novo ate 2 tentativas.
Se falhar 2x, compensar com 2-3 `perplexity_search` por skill.

### Etapa 1 — Identificar skills do cargo (1 research + 2-3 search)

Objetivo: descobrir quais competencias o mercado GLOBAL pede pra esse cargo.

**Comecar com 1 reason (project brief style):**
```
Research the core competencies and skills required for a {cargo} role in 2025-2026.
Focus on: technical skills (tools, platforms, APIs, setup) and strategic skills (frameworks, methodologies, expert practices).
Evaluate what top companies globally are hiring for in this role.
Output: structured list of 6-10 skills, classified as technical or strategic, with market demand level for each.
```

**Complementar com 2-3 search (intent-first, drill-down):**
- "Compare technical vs strategic skills for {cargo} roles 2025 2026 evaluating market demand"
- "Most in-demand {cargo} certifications and expertise areas 2026"
- "{cargo} skills framework what top companies are hiring for 2025 2026"

**Principios de query:**
- Intent-first: comecar com verbo ("Research", "Compare", "Analyze")
- Uma tarefa por query — nao misturar identificacao com analise
- Constraints explicitas: ano, formato de output, profundidade
- Research como project brief: goal + focus + deliverable

**OUTPUT:** Lista de 6-10 skills/competencias que o mercado pede.
Separar em dois tipos:
- **Tecnicas** — como a ferramenta/plataforma funciona (docs, APIs, setup)
- **Estrategicas** — como usar pra gerar resultado (frameworks, metodologias, experts)

### Etapa 2 — Deep dive em CADA skill (1 research + 1-2 search por skill)

Objetivo: aprofundar cada competencia identificada na Etapa 1.

Para CADA skill da lista, usar reason no formato **project brief** (nao pergunta simples):

**Template de reason por skill:**
```
Provide a comprehensive analysis of {skill} best practices and strategies in 2025-2026.
Context: building a specialist profile for a {cargo} role.
Include: key frameworks from leading practitioners, official documentation references,
tools and platforms, common pitfalls to avoid, and measurable success metrics.
Structure the response as: Overview → Key frameworks → Tools/platforms → Expert practitioners → Common mistakes.
```

**Template de search complementar (drill-down):**
```
"{skill} official documentation setup guide 2026"
"Top {skill} practitioners strategies and measurable results 2025 2026"
```

Exemplo para gestor de trafego (8 skills identificadas):
```
Skill 1 - Campaign Architecture:
  research: "Provide a comprehensive analysis of Meta Ads campaign architecture
    best practices in 2025-2026. Context: building a traffic specialist profile.
    Include: CBO vs ABO vs Advantage+ decision framework, campaign structure patterns,
    budget allocation models. Structure: Overview → Frameworks → Tools → Experts → Pitfalls."
  search: "Meta Ads Advantage+ Shopping campaigns setup guide 2026"

Skill 2 - Tracking & Attribution:
  research: "Provide a comprehensive analysis of server-side tracking and attribution
    for paid social in 2025-2026. Include: CAPI implementation, iOS privacy changes impact,
    attribution models comparison, first-party data strategies."

Skill 3 - Creative Strategy:
  research: "Analyze paid social creative strategy frameworks used by top practitioners
    in 2025-2026. Include: hook formulas, UGC production workflows, angle-based testing
    methodologies, creative fatigue management, performance benchmarks."
  search: "best performing ad creatives Meta Ads 2026 examples formats"

Skill 4 - Budget & Scaling:
  research: "Analyze Meta Ads budget scaling strategies and optimization frameworks
    in 2025-2026. Include: CPA/ROAS targets by vertical, scaling triggers, kill rules,
    learning phase management, budget pacing strategies."

... (continuar para cada skill com o mesmo padrao de project brief)
```

**Principios de query para deep dive:**
- Research = project brief: goal + context + scope + structure desejada
- Especificar o que incluir (frameworks, practitioners, pitfalls) — nao deixar vago
- Uma skill por research — nao misturar 2 skills na mesma query
- Search = drill-down pontual quando research deixou lacuna

Pesquisa GLOBAL — EUA, Europa, Asia, tudo. O que os melhores do mundo estao fazendo.
Nao limitar ao mercado brasileiro. Os experts podem ser americanos, europeus, asiaticos.

**Quantidade estimada: 10-20 buscas** (depende da quantidade de skills). Cada skill merece pelo menos 1 research.

### Etapa 3 — Contexto do nicho do cliente (2-3 buscas via search)

Objetivo: adaptar o conhecimento global ao nicho especifico da empresa.

Ler `.claude/brand/voice.md` e `.claude/company.md` para entender o setor.

**Usar search (intent-first, com constraints):**
- "Analyze {cargo} role specifically for {setor} companies 2025 2026 unique challenges and requirements"
- "Compare {setor} specific tools platforms integrations that a {cargo} must know 2026"
- "{setor} {cargo} case studies success metrics benchmarks 2025 2026"

Essa etapa NAO e sobre mercado brasileiro — e sobre o NICHO do cliente.
Se o cliente e edtech, buscar particularidades de edtech. Se e SaaS, buscar SaaS.

**Total estimado: 20-30 buscas.** A profundidade da skill depende diretamente da qualidade desta pesquisa.

### Resumo de ferramentas por etapa

| Etapa | Ferramenta principal | Formato de query | Quantidade |
|-------|---------------------|-----------------|------------|
| 1 - Identificar skills | 1 research + 2-3 search | Project brief → drill-down | 3-4 |
| 2 - Deep dive | 1 research por skill + search complementar | Project brief detalhado por skill | 10-20 |
| 3 - Contexto nicho | search | Intent-first com constraints | 2-3 |

**Nao avancar sem completar as 3 etapas.**

### Salvar notas de pesquisa

Ao final das 3 etapas, salvar TUDO em `.claude/research/{id-do-cargo}/`:

```
.claude/research/{id-do-cargo}/
├── etapa-1-skills.md        ← skills identificadas + classificacao tecnico/estrategico
├── etapa-2-deepdive.md      ← consolidacao de todos os deep dives por skill
├── etapa-3-nicho.md         ← contexto do nicho do cliente
└── scorecard.md             ← criado no Gate 3 (competencias + pesos)
```

Por que salvar:
- **Segundo spawn**: o subagent que cria arquivos (Gate 6) recebe a pesquisa COMPLETA, nao um resumo
- **Banco de candidatos**: se o fundador quiser contratar outro candidato da mesma pesquisa, nao precisa refazer 30 buscas
- **Auditoria**: fundador pode revisar a qualidade da pesquisa
- **Treinar**: `/treinar` pode comparar com o que ja foi pesquisado e evitar duplicacao

Formato dos arquivos: markdown com headers por skill/topico. Conteudo bruto da pesquisa, nao resumo.
Se o cargo ja tem pasta em `.claude/research/`, ler antes — pode reaproveitar pesquisa anterior.

## Gate 3: Scorecard de competencias
**Criterio de saida:** 4-6 competencias-chave definidas para o cargo.

Montar o scorecard A PARTIR das skills identificadas no Gate 2:
- Selecionar as 4-6 competencias mais criticas (nem todas as 6-10 viram scorecard)
- Cada competencia tem peso: **essencial** ou **diferencial**
- Essencial = sem isso nao contrata. Diferencial = bonus, desempata.

Exemplo para gestor de trafego:
| Competencia | Tipo |
|-------------|------|
| Campaign Architecture (CBO/ABO/Advantage+) | essencial |
| Tracking & Attribution (CAPI, server-side) | essencial |
| Creative Strategy (hooks, UGC, angles) | essencial |
| Budget Scaling & Optimization | essencial |
| Automation via API (Marketing API) | diferencial |
| Cross-platform (TikTok, Google) | diferencial |

O scorecard garante avaliacao objetiva — sem ele, candidatos sao montados por intuicao.

**Nao avancar sem scorecard definido.**

## Gate 4: Candidatos avaliados
**Criterio de saida:** 2-3 candidatos montados e pontuados contra o scorecard.

Para cada candidato definir:
- **Nome** (brasileiro, humano, variado)
- **ID** (kebab-case: `rafael-trafego`)
- **Perfil** (foco, personalidade, postura)
- **Pontuacao no scorecard** (competencia por competencia)
- **Forte/Fraco** (trade-offs claros)
- **Ideal para** (qual cenario esse perfil brilha)

Cada candidato tem um FOCO diferente baseado nas skills:
- Candidato A: forte em tecnico (tracking, API, automacao) — ideal pra escala
- Candidato B: forte em estrategico (criativos, angulos, copy) — ideal pra performance
- Candidato C: generalista equilibrado — ideal pra time pequeno

Retornar candidatos com tabela comparativa:
- Scorecard preenchido por candidato
- Recomendacao com justificativa
- Trade-offs explicitos

Salvar candidatos em `.claude/research/{id-do-cargo}/candidatos.md` com perfil completo e scorecard.
Candidatos nao aprovados ficam no "banco de talentos" — podem ser contratados depois sem refazer pesquisa.

**Nao avancar sem retornar candidatos e ESPERAR aprovacao do fundador.**

Salvar candidatos em `.claude/research/{id-do-cargo}/candidatos.md` com perfil completo e scorecard.
Candidatos nao aprovados ficam no "banco de talentos" — podem ser contratados depois sem refazer pesquisa.

## Gate 5: Aprovacao do fundador
**Criterio de saida:** Fundador confirmou qual candidato.

Aguardar. Se o fundador nao responder, nao criar nada. Se pedir mudancas, voltar ao gate necessario.

**Nunca criar arquivos sem aprovacao explicita do fundador.**

## Gate 6: Criacao com qualidade
**Criterio de saida:** SKILL.md com minimo 100 linhas e todas as secoes obrigatorias.

A SKILL.md deve conter TODO o conhecimento da pesquisa do Gate 2, organizado em:

```markdown
# {Competencia} — Specialist

## Dominio tecnico
{Tudo da pesquisa: plataformas, APIs, setup, configuracoes, docs oficiais}

## Dominio estrategico
{Frameworks, metodologias, best practices dos experts globais}

## Como trabalha
{Processo passo a passo de execucao}

## Regras
{Limites, o que nunca fazer, como reportar}

## Exemplos
{2-3 cenarios concretos de atuacao}
```

A separacao tecnico/estrategico e CRITICA:
- Tecnico = o que vem de docs oficiais e setup (nao muda com opiniao)
- Estrategico = o que vem de experts e mercado (muda com treinamento futuro)

Qualidade minima: o especialista deve saber MAIS sobre o tema do que a media. A pesquisa do Gate 2 e o que garante isso.

Ver instrucoes de criacao de agent e registro no SKILL.md principal do RH.

## Gate 7: Registro e report
**Criterio de saida:** 3 arquivos criados + consistentes + fundador informado.

Verificar consistencia:
- ID igual em employees.json, agents/{id}.md e skills/{id}/SKILL.md
- Tier no employees.json bate com model no agents/{id}.md
- Tools no employees.json batem com tools no agents/{id}.md
- Skills no employees.json referencia o nome correto da skill

Reportar:
- Nome e cargo do contratado
- Resumo do perfil (1-2 frases)
- Scorecard resumido (competencias atendidas)
- Onde estao os arquivos criados
- Pronto para ser spawnado
