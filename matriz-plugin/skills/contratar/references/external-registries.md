# External Registries — doc de referência

**Introduzido em:** v3.22.0 (2026-04-22)
**Usado por:** `scripts/fetch-registries.py` + `scripts/scorecard-filter.py` (consome cache)
**Complementa:** `fetch-external-skills.py` (7 repos GitHub canônicos)

## O que cobre

3 registries comunitários que agregam skills além do que repos GitHub puros têm — com metadata extra (ratings, install counts, stars por skill, recency).

| Registry | URL | Schema | Status scraper |
|---|---|---|---|
| `aiskillstore` | aiskillstore.io | client-rendered (não Next.js standard) | ⚠️ URL retorna 404 — precisa investigar rota atual |
| `agentskill` | agentskill.sh | Next.js client-rendered | ⚠️ `__NEXT_DATA__` não tem skills diretamente — precisa refinement |
| `aiagents` | aiagentsdirectory.com | Next.js com SSR + `__NEXT_DATA__` | ✅ **funcional** (v3.22) |

## Volume disponível (validated 2026-04-22)

- aiagentsdirectory.com: ~12 skills por query (search=controller). Total: estimado alguns milhares no catálogo inteiro.
- Campos extraídos: `name`, `description`, `github_url`, `stars`, `source_repo`, `last_commit`, `install_command`.
- Indexa principalmente skills oficiais da Anthropic (`anthropics/skills`) + outros sources curados.

## Como usar (standalone)

```bash
# Todos os registries + cache
python3 scripts/fetch-registries.py --all --cache

# Um registry específico
python3 scripts/fetch-registries.py --registry aiagents --search "controller"

# Só do cache (offline)
python3 scripts/fetch-registries.py --from-cache --json

# Output markdown human-readable
python3 scripts/fetch-registries.py --all --search "finance"
```

## Integração com scorecard-filter

`scorecard-filter.py` consome AMBOS caches automaticamente:

```bash
# Combina external-skills-cache.json (GitHub) + registries-cache.json
python3 scripts/scorecard-filter.py \
  --scorecard-items "brand guidelines,design system" \
  --top 10 --markdown
```

Output mostra source de cada skill:
- `github_canonical` — veio do cache GitHub (7 repos canônicos)
- `registry_aiagents` / `registry_aiskillstore` / `registry_agentskill` — veio de registry

## Arquitetura do scraper

Estrutura extensível pra adicionar mais registries no futuro:

```python
REGISTRIES = {
  "nome_registry": {
    "base_url": "https://...",
    "search_path": "/skills?q={keyword}",
    "type": "registry_html",
    "scraper": "scrape_nome_registry",
    "notes": "Requirements/limitações do scraper",
  }
}

def scrape_nome_registry(keyword):
    # 1. HTTP GET via urllib
    # 2. Tenta extrair __NEXT_DATA__ (Next.js SSR)
    # 3. Fallback: regex básico no HTML
    # 4. Retorna [{name, description, github_url, import_url, metadata}]
```

Cada scraper segue o mesmo schema de output → facil agregar no filter.

## Limitações conhecidas

### Dos scrapers
1. **aiskillstore.io**: API `/skills?q=X` retorna 404. Site mudou rota. Refinar.
2. **agentskill.sh**: `__NEXT_DATA__` existe mas pageProps.skills não. Data vem via client fetch. Precisa firecrawl headless.
3. **Sem retry**: rate limit ou falha temporária = retorna vazio sem retry.
4. **Sem scraping JS-rendered**: pra sites que só populam via JS, urllib não basta. Ideal: integração com `firecrawl_scrape` (mcp plugin) que vira fallback automático.

### Da arquitetura
1. **Scraper fragile**: schema de cada site muda; scrapers precisam manutenção.
2. **Sem dedup cross-registry**: mesma skill aparecendo em 2 registries conta 2×.
3. **Sem recency scoring real**: recency hardcoded 0.5; aiagents tem `last_commit` mas não é usado ainda.
4. **Cache single-query**: cache é per-query-keyword. Pra queries diferentes, refetcha.

## Roadmap

- **v3.22** (este commit): estrutura + aiagents funcional
- **v3.23**: integração com firecrawl_scrape como fallback pra Next.js client-rendered
- **v3.24**: scrapers refinados pra aiskillstore + agentskill
- **v4.0**: usa scorecard-filter cross-cache no refactor do /contratar

## Para o subagent #4 (external-registries-scanner) do pipeline v4.0

Quando o refactor acontecer, o subagent #4 vai invocar:

```
1. python3 scripts/fetch-registries.py --all --cache
   (refresh opcional; skip se cache < 24h)
2. python3 scripts/scorecard-filter.py --scorecard {scorecard.yaml} --top 20 --json
3. Retorna JSON pro main session agregar
```

Budget estimado: 10-15k tokens (pequeno, dados vêm do cache local).
