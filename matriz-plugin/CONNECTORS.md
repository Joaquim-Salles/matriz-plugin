# Conectores — Empresa

Skills e agents referenciam ferramentas por categoria (`~~placeholder`).
Este arquivo mapeia cada placeholder para as ferramentas concretas.

Ao trocar de ferramenta (ex: Perplexity → Tavily), atualize APENAS este arquivo
e o `.mcp.json` — as skills continuam funcionando sem alteracao.

## Mapeamento

| Categoria | Placeholder | Default (configurado) | Alternativas |
|-----------|-------------|----------------------|--------------|
| Pesquisa profunda | `~~deep-research` | `mcp__perplexity__perplexity_reason` | Tavily deep search, Google Search API |
| Pesquisa rapida | `~~quick-research` | `mcp__perplexity__perplexity_search` | WebSearch, Tavily quick |
| Raspagem de paginas | `~~scrape` | Jina Reader (`WebFetch("https://r.jina.ai/{url}")`) | firecrawl_scrape, WebFetch direto |
| Raspagem fallback | `~~fetch` | `WebFetch` | curl, httpx |
| Navegacao social | `~~browse` | `claude-in-chrome` | Apify, browser MCP |

## Padroes de uso

### ~~deep-research
Analise profunda e deep dives. Tratar a query como **project brief** (goal + context + scope + structure).
Ideal para pesquisas iniciais de mercado, validacao de frameworks, analise de experts.

### ~~quick-research
Fatos rapidos, drill-down pontual. Usar formato **intent-first** (comecar com verbo: Compare, Analyze, List).
Ideal para complementar deep research, verificar dados pontuais, localizar URLs.

### ~~scrape
Raspar conteudo real de paginas. Usar **Jina Reader** como padrao:
```
WebFetch("https://r.jina.ai/https://exemplo.com")
```
Jina renderiza JavaScript, retorna Markdown limpo, gratis, sem API key.
Obrigatorio para: constraints de plataforma, changelogs, docs oficiais, install counts.

Fallback chain:
1. Jina Reader (`r.jina.ai`) — default, funciona em SPAs
2. `firecrawl_scrape` — se Firecrawl MCP estiver instalado
3. `WebFetch` direto — ultimo recurso (nao renderiza JS)

### ~~fetch
Buscar conteudo de URL conhecida (raw files, APIs, JSON).
Diferente de ~~scrape: ~~fetch nao precisa renderizar JS, so pegar o conteudo.
Usar `WebFetch` direto (sem Jina).

### ~~browse
Navegar como humano em redes sociais (Instagram, LinkedIn, TikTok).
APIs dessas plataformas sao restritas — browser automation contorna.
Fallback: `~~quick-research` buscando "{nome} site:instagram.com".

## Regras

1. **Portabilidade**: skills usam `~~placeholder` no corpo. Trocar ferramenta = editar CONNECTORS.md
2. **Fallback chain**: se o default falhar, tentar alternativas na ordem listada
3. **Agent frontmatter**: `tools:` e `mcpServers:` usam nomes reais (config tecnica, nao placeholder)
4. **References detalhadas**: podem usar nomes reais para clareza — mapeiam para o `~~` da categoria
5. **Jina Reader**: para ~~scrape, SEMPRE prefixar com `https://r.jina.ai/` — nao usar WebFetch direto em sites desconhecidos

## MCP configurado (.mcp.json)

| MCP | Categoria | Requer token |
|-----|-----------|-------------|
| `perplexity` | ~~deep-research, ~~quick-research | `PERPLEXITY_SESSION_TOKEN` + `PERPLEXITY_CSRF_TOKEN` |

## MCPs opcionais (instalar separadamente)

| MCP | Categoria | Como instalar |
|-----|-----------|---------------|
| `firecrawl` | ~~scrape (alternativa ao Jina) | Plugin Firecrawl ou API key |
| `claude-in-chrome` | ~~browse | Extensao Chrome + MCP |
