# empresa

Plugin do [Claude Code](https://docs.claude.com/claude-code) pra criar e operar **times de agentes especialistas** — empresas comerciais ou EUpresas pessoais — onde o fundador delega domínios inteiros pra agentes contratados via RH automatizado.

**Versão atual:** v4.3.4 · [CHANGELOG](CHANGELOG.md) · [Arquitetura](ARCHITECTURE.md) · [Convenções](CLAUDE.md)

## Documentação

Este diretório é o **plugin instalado** (skills, hooks, scripts). Pra contexto completo, instalação, e exemplos de uso, ver o [README do repo](../README.md).

## Estrutura

```
matriz-plugin/
├── .claude-plugin/plugin.json    # metadata + versão
├── CLAUDE.md                     # convenções operacionais (loaded em toda sessão)
├── ARCHITECTURE.md               # arquitetura completa (3 camadas + dev loop)
├── CONNECTORS.md                 # placeholders ~~deep-research, ~~scrape, etc.
├── CHANGELOG.md                  # histórico de versões (Keep a Changelog)
├── agents/rh.md                  # template do agent RH (LIA)
├── hooks/hooks.json              # hooks defensivos (block-direct-research, etc.)
├── scripts/                      # hooks scripts + dashboard + check-update
├── skills/                       # 18 skills user-invocable
└── docs/feedback.md              # log de feedback dogfood
```

## Skills

| Categoria | Skills |
|-----------|--------|
| **Criação** | `criar-empresa`, `criar-eupresa` |
| **Gestão dia-a-dia** | `admin`, `status`, `ops`, `diagnostico` |
| **Time** | `contratar`, `treinar`, `atualizar`, `avaliar`, `onboarding`, `hr` |
| **Contexto** | `contexto`, `feedback` |
| **Portfolio** | `importar`, `exportar`, `migrar`, `publicar` |

## Pré-requisitos

- [Claude Code](https://docs.claude.com/claude-code)
- Skill **`/pesquisa`** (motor padrão de pesquisa externa — ver [CLAUDE.md §6.5 Lei 3](CLAUDE.md))
- MCPs recomendados: Perplexity, Firecrawl, Gmail/Calendar/Drive

## Versionamento

Semver via convention commits:
- `fix:` → patch (4.3.0 → 4.3.1)
- `feat:` → minor (4.3.0 → 4.4.0)
- `feat!:` ou `BREAKING:` → major (4.x → 5.0.0)

Releases tagged em git. `git checkout v4.3.4` pra inspecionar versão específica.

## Contribuindo

Plugin mantido por Thales Laray. Issues e contribuições via [github.com/thaleslaray/empresa](https://github.com/thaleslaray/empresa).
