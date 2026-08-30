# Architecture

Este documento descreve a arquitetura alto-nível do plugin `matriz` — onde mora
cada coisa e como as peças se relacionam. Segue o padrão [matklad 2021](https://matklad.github.io/2021/02/06/ARCHITECTURE.md.html).

**Escopo:** estrutura interna do plugin + boundary com o workspace do fundador.
**Fora de escopo:** paths absolutos do sistema do usuário (ver CLAUDE.md do Claude Code platform).

---

## Visão geral

O plugin `matriz` bootstrapa e gerencia **empresas de IA** — organizações onde
agentes Claude atuam como funcionários especializados (marketing, RH, vendas, etc.).
Cada empresa é um diretório independente com `.claude/` contendo brand, employees,
ops e research próprios.

**Entry points primários:**
- `/matriz:criar-empresa` — cria empresa (+ bootstrapa workspace se primeira vez)
- `/matriz:admin` — lista/entra numa empresa existente (READ-only)

**Entry point meta:**
- `/matriz:feedback` — captura feedback sobre o próprio plugin + opcionalmente aplica fix

---

## Codemap

```
matriz-plugin/
├── .claude-plugin/plugin.json    — metadata (version, name, author)
├── .mcp.json                     — MCP servers (connectors externos)
├── CHANGELOG.md                  — histórico de releases (Keep a Changelog)
├── CLAUDE.md                     — regras operacionais (invariantes comportamentais)
├── CONNECTORS.md                 — docs dos MCP connectors
├── ARCHITECTURE.md               — este arquivo
├── agents/
│   └── rh.md                     — LIA, a RH agent (primeira contratação)
├── skills/                       — comandos slash /matriz:<name>
│   ├── admin/                    — painel: lista, seleciona, carrega contexto
│   ├── criar-empresa/            — bootstrap empresa + workspace (primeira vez)
│   ├── contratar/                — pesquisa de mercado + hire especialista
│   ├── treinar/                  — onboarding com material externo (URL, PDF)
│   ├── atualizar/                — re-valida conhecimento de funcionário
│   ├── diagnostico/              — consultoria estratégica pra fundador
│   ├── status/                   — snapshot do time
│   ├── ops/                      — painel operacional (tracking, campanhas, alertas)
│   ├── hr/                       — skill da agente LIA (reutilizada)
│   ├── onboarding/               — valida/instala ferramentas de funcionário novo
│   ├── publicar/                 — publica skill local no catálogo do plugin
│   └── feedback/                 — captura feedback sobre o plugin + fix-on-the-spot
├── docs/
│   ├── feedback.md               — inbox de feedback real (📥/✅/🗑️)
│   └── best-practices-*.md       — reference docs internos
├── hooks/
│   └── hooks.json                — event hooks do plugin
└── scripts/
    ├── check-update.sh           — verifica update disponível
    ├── dashboard.sh              — dashboard status do time
    └── validate-stage.sh         — validação de stages (onboarding)
```

---

## Invariantes arquiteturais

Invariantes são regras expressas como **ausência** de algo. São difíceis de
descobrir lendo código, por isso explicitadas aqui.

### I1. Separação agents/ vs skills/

- `agents/` contém **teammates** spawned via Agent Teams. Podem receber `SendMessage`.
- `skills/` contém **comandos user-invocable** (`/matriz:<name>`). Não recebem `SendMessage`.

**Nunca misturar**: uma skill que precisa colaborar com outros agentes vai em
`agents/`, não em `skills/`.

### I2. DEV é source of truth

Existem 3 cópias físicas do plugin:
1. **DEV** em `~/code/projetos/plugins/matriz/matriz-plugin/` (onde o autor edita)
2. **Marketplace clone** em `~/.claude/plugins/marketplaces/thaleslaray-matriz/matriz-plugin/`
3. **Cache versionado** em `~/.claude/plugins/cache/thaleslaray-matriz/empresa/{version}/`

**Regra:** autor edita **APENAS** DEV. Marketplace e cache são gerados pelo Claude Code
via `/plugin marketplace update` + `/reload-plugins`. Editar as cópias 2 ou 3 diretamente
é destrutivo — próxima sync sobrescreve.

### I3. SKILL.md mínimo 100 linhas

Regra 6 do CLAUDE.md. Skills curtas demais não conseguem:
- Documentar trigger phrases suficientes (triggering accuracy ruim)
- Expressar fluxo completo (usuário precisa inferir)
- Passar no eval do plugin-eval

### I4. Skills operam em cwd relativo

Exceto `/matriz:admin` e `/matriz:criar-empresa` (entry points que cd'am), todas
as outras skills assumem que `pwd` é o diretório de uma empresa em
`~/workspace/companies/{slug}/`. Se não for, devem falhar graciosamente — não
adivinhar qual empresa o fundador quis.

### I5. AskUserQuestion obrigatório em decisões

Regra 4 do CLAUDE.md. Nunca perguntas em texto solto. Opções numeradas quando há
opções claras. Zero ambiguidade sobre o que o fundador tá escolhendo.

### I6. Git como histórico

Regra 1 do CLAUDE.md. Toda mudança em `.claude/` (de uma empresa) termina com
commit + push. O repo remoto é fonte de verdade.

### I7. Fix publica imediato, feat pode esperar

**Apenas neste plugin matriz** (não vale pra `.claude/` de empresas):

- `fix:` → `/matriz:feedback` commita + pusha imediato (bugs são objetivos)
- `feat:` → `/matriz:feedback` pergunta "publicar agora ou pendente?". Se pendente,
  fica como uncommitted changes em DEV até o fundador decidir publicar (via
  `/matriz:feedback` modo hub) ou descartar (via `git checkout`).

Motivação: features são decisões que podem não durar; fix é correção que não tem
ambiguidade. Dar flexibilidade pra feat evita poluição de git history com
experimentos abandonados. Veja `skills/feedback/SKILL.md` Fase 4pre.

---

## Boundaries

### O plugin vs o workspace do fundador

**O plugin** (este repo) é **código**: skills, agents, hooks, scripts, docs
internos. Vive em `~/code/projetos/plugins/matriz/matriz-plugin/`.

**O workspace** (dados que o plugin cria) vive em `~/workspace/`:
- `~/workspace/personal/` — área pessoal do fundador (não gerenciada por este plugin)
- `~/workspace/companies/{slug}/` — **empresas** criadas via `/matriz:criar-empresa`

**Regra:** plugin NÃO coloca código do plugin em `~/workspace/`, e NÃO coloca
dados de empresa em `~/code/`. São mundos separados por design.

### External invariants (Claude Code platform)

Alguns paths são impostos pelo Claude Code, não pelo plugin. Documentação oficial:
- Marketplaces: https://code.claude.com/docs/en/plugin-marketplaces
- Plugin reference: https://code.claude.com/docs/en/plugins-reference

Convenções que valem tanto pra este plugin quanto pra qualquer plugin Claude Code:
```
~/.claude/plugins/marketplaces/{owner}/{plugin}/   — clone do github
~/.claude/plugins/cache/{owner}/{plugin}/{version}/ — versioned install
~/.claude/settings.json → enabledPlugins            — ativa/desativa plugins
```

---

## Convenção de workspace

Entry points (`admin`, `criar-empresa`) garantem que toda empresa nasce em:

```
~/workspace/companies/{slug}/
├── .claude/
│   ├── agents/            — agentes desta empresa específica
│   ├── brand/
│   │   ├── voice.md       — tom, linguagem, palavras
│   │   ├── audience.md    — pra quem fala
│   │   ├── products.md    — o que vende
│   │   ├── founder.md     — perfil do fundador
│   │   └── stack.md       — ferramentas
│   ├── ops/
│   │   ├── accounts.yaml  — contas em plataformas externas
│   │   └── alerts.yaml    — alertas operacionais
│   ├── research/          — pesquisas contextuais
│   ├── skills/            — skills customizadas desta empresa
│   ├── agent-memory/      — memória draft por agente
│   ├── company.md         — perfil/missão da empresa
│   └── employees.json     — registro de funcionários IA
└── (outros arquivos criados pelo fundador/agentes)
```

**Invariante:** cada empresa é um git repo independente. `git init` no Step 2
da `/matriz:criar-empresa` é explícito.

---

## Dev loop (pra quem mantém este plugin)

Sequência completa pra mudanças no plugin chegarem ao Claude Code ativo:

```
1. Editar em DEV
   cd ~/code/projetos/plugins/matriz/matriz-plugin

2. Testar localmente (se aplicável)
   - Para skills: rodar plugin-eval:compare old vs new
   - Para descriptions: rodar skill-creator/run_eval

3. Commit A + Commit B (padrão atômico-referência, ver /matriz:feedback Fase 4)
   cd ~/code/projetos/plugins/matriz
   git add {arquivos}
   git commit -m "{type}({scope}): {descrição}"
   # Capturar HASH_A
   # Substituir {HASH_PLACEHOLDER} no CHANGELOG pelo HASH_A
   git add CHANGELOG.md docs/feedback.md
   git commit -m "chore(changelog): substitute hash placeholder for $HASH_A"

4. Push
   git push origin master

5. Sincronizar marketplace local (manual pelo fundador)
   /plugin marketplace update thaleslaray-matriz
   /reload-plugins
```

**NUNCA `git commit --amend`** — amend muda hash, deixa referência no CHANGELOG órfã.
Aprendizado via dogfood (v3.6.2). Ver `docs/feedback.md` entry 2026-04-18 10:12.

---

## Versionamento

Segue [Semantic Versioning](https://semver.org/lang/pt-BR/):
- `fix:` → patch (3.6.0 → 3.6.1)
- `feat:` → minor (3.6.0 → 3.7.0)
- `feat!:` → major (3.x → 4.0.0)

Versão atual em `.claude-plugin/plugin.json`. Cada fix/feat atualiza automaticamente
via `/matriz:feedback` quando fix-on-the-spot é aplicado.

---

## Convenções de nome

| Camada | Idioma |
|--------|--------|
| Paths de sistema (folders, files) | Inglês |
| Comandos/skills user-facing (`/matriz:X`) | Português |
| Conteúdo das skills e docs internos | Português |
| Código (variáveis, funções) | Inglês |

Mistura deliberada: paths EN pra evitar encoding issues e seguir convenção Unix,
comandos PT pra respeitar a língua nativa do fundador.

---

## Referências externas

- **Padrão matklad:** https://matklad.github.io/2021/02/06/ARCHITECTURE.md.html
- **awesome-architecture-md:** https://github.com/noahbald/awesome-architecture-md
- **Keep a Changelog:** https://keepachangelog.com/pt-BR/1.1.0/
- **Claude Code plugin docs:** https://code.claude.com/docs/en/plugins
