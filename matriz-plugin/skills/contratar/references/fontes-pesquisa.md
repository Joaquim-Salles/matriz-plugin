## Fontes de pesquisa obrigatorias (marketplace de skills)

| # | Fonte | Acesso | Papel |
|---|-------|--------|-------|
| 1 | **openclaw/skills** | Script `search-skills.sh` | Descoberta (130k+ skills, fonte principal) |
| 2 | **Perplexity** | perplexity_search | Descoberta complementar (skills fora do openclaw) |
| 3 | **skills.sh** | firecrawl_scrape (JSON extraction) | Qualidade — install counts por skill individual |
| 4 | **sickn33/antigravity-awesome-skills** | `gh api` tree + cross-reference | Qualidade — curadoria manual (350+ skills) |
| 5 | **msitarzewski/agency-agents** | `gh api` tree + WebFetch raw | Personalidades e workflows (142 agentes, 12 divisoes) |
| 6 | **coreyhaines31/marketingskills** | `gh api` tree + WebFetch raw | Referencia primaria marketing (32 skills com evals, practitioner) |
| 7 | **VoltAgent/awesome-agent-skills** | WebFetch README raw | Indice curado (549+ skills, ~70 marketing-adjacent) |
| 8 | **alirezarezvani/claude-skills** | `gh api` tree + WebFetch raw | Cherry-pick references e scripts Python (43 marketing skills) |

### Como buscar

**Fonte principal — openclaw (OBRIGATORIO):**
```bash
./commands/scripts/search-skills.sh "keyword1|keyword2|keyword3" 30
```
Montar keywords compostas a partir do cargo + contexto. Exemplo:
- Estrategista MKT: `"marketing|growth|funnel|copywriting|positioning|icp|sales-funnel|landing-page|email-sequence|cro|pricing-strategy|content-strategy|buyer-persona"`
- Gestor de trafego: `"meta-ads|facebook-ads|media-buy|ad-optimization|campaign|roas|cpa|pixel|attribution|retargeting"`
- Copywriter: `"copywriting|copy|headline|sales-page|email-copy|landing-page|persuasion|direct-response"`

O script retorna nome + description. Selecionar top 5-8 por relevancia ao contexto.

**Fonte complementar — web:**
```
perplexity_search: "Claude Code skill {cargo} {nicho} 2025 2026"
```
Nota: skills.sh NAO tem busca por keyword. Usar apenas para consultar
install counts de skills individuais (FASE 2 do Stage 2).

**Fonte de personalidades e workflows — agency-agents:**
```bash
gh api repos/msitarzewski/agency-agents/contents/{divisao} --jq '.[].name'
```
Divisoes relevantes por cargo:
- Marketing: `marketing/` (18 agentes — growth, content, social, carousel)
- Trafego/Ads: `paid-media/` (7 agentes — PPC, tracking, creative strategist)
- Estrategia: `strategy/` (nexus, playbooks, runbooks)
- Vendas: `sales/` (8 agentes — outbound, discovery, deal)
- Produto: `product/` (4 agentes — sprint, trend, feedback)

Para cada agente relevante: `WebFetch` do raw GitHub URL para ler conteudo.
Extrair: personalidade, workflow steps, metricas de sucesso, critical rules.
NAO sao skills Claude Code — sao prompts estruturados. Usar como fonte de
mineracao para personality traits, decision trees e SOPs, nao como pacotes.

**Fonte de referencia marketing — coreyhaines31/marketingskills (PRIORIDADE para cargos marketing):**
```bash
gh api repos/coreyhaines31/marketingskills/git/trees/main?recursive=1 --jq '.tree[].path' | grep SKILL.md
```
32 skills 100% marketing com evals + references. Criado por Corey Haines (Conversion Factory).
Skills relevantes por cargo:
- Copywriter: `copywriting/`, `copy-editing/`, `content-strategy/`, `social-content/`
- Trafego/Ads: `paid-ads/`, `ad-creative/`, `competitor-alternatives/`
- Tracking: `analytics-tracking/` (inclui ga4-implementation.md, gtm-implementation.md)
- Growth: `launch-strategy/`, `churn-prevention/`, `referral-program/`, `pricing-strategy/`
- CRO: `page-cro/`, `form-cro/`, `popup-cro/`, `onboarding-cro/`, `signup-flow-cro/`
- Email: `email-sequence/`, `cold-email/`

Arquitetura hub: `product-marketing-context/` e referenciada por todas as outras.
Cada skill tem `evals/evals.json` — usar como benchmark de qualidade.
Para ler: `WebFetch` do raw GitHub URL do SKILL.md + references/.

**Fonte de indice curado — VoltAgent/awesome-agent-skills:**
```bash
WebFetch "https://raw.githubusercontent.com/VoltAgent/awesome-agent-skills/main/README.md"
```
549+ skills indexadas com links diretos. Usar como catalogo de descoberta
quando openclaw nao retorna resultados suficientes. Filtrar por categoria
no README (Marketing, Growth, SEO, Email, Social, Analytics).

**Fonte de cherry-pick — alirezarezvani/claude-skills:**
```bash
gh api repos/alirezarezvani/claude-skills/git/trees/main?recursive=1 --jq '.tree[].path' | grep marketing-skill
```
43 marketing skills com references/ e scripts Python (ad_copy_validator.py,
tracking_plan_generator.py, sample_size_calculator.py). Mass-produced mas
references sao uteis como material de pesquisa. NAO importar skills inteiras
— extrair apenas references e scripts relevantes pro cargo.

