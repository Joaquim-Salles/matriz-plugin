# empresa

> Mirror deste repo mantido por [Joaquim Salles](https://github.com/Joaquim-Salles) para facilitar a distribuição. Autoria e desenvolvimento original: [Thales Laray](https://github.com/thaleslaray/empresa).

Plugin do [Claude Code](https://docs.claude.com/claude-code) pra criar e operar **empresas de IA** — onde o fundador delega domínios inteiros pra agentes especialistas contratados via RH automatizado.

**Versão atual:** v4.3.2 · [CHANGELOG](empresa-plugin/CHANGELOG.md) · [Arquitetura](empresa-plugin/ARCHITECTURE.md)

---

## O que é

Uma empresa tradicional tem gestor humano que **opera** o domínio (CFO faz DARF, CMO faz campanha). Em empresa-IA solo founder, o fundador frequentemente **não opera** — delega tudo pra IA. Só que delegar precisa de estrutura: quem decide o que contratar? Como o agente sabe da empresa? Como ele colabora com outros agentes?

Esse plugin resolve isso com 3 camadas:

1. **Biblioteca pública** (`.claude/brand/`) — voz, público, produtos, stack, time humano. Todo agente consulta
2. **Time de IA** (`.claude/agents/` + `employees.json`) — especialistas contratados via RH, cada um com skill própria
3. **Estado operacional** (`.claude/ops/`) — dados vivos (contas, alertas, métricas) owned por agentes específicos

O RH (agente **LIA**) contrata via **scorecard-first**: infere o que o cargo precisa cruzando domain knowledge + `brand/` + time atual + prompt do fundador, apresenta pro fundador **validar** (não "ditar do zero"), busca skills existentes pra herdar, e só pesquisa externo nos gaps.

---

## Instalação

Precisa ter [Claude Code](https://docs.claude.com/claude-code) instalado primeiro.

```bash
# 1. Adicionar o marketplace
claude plugin marketplace add thaleslaray/empresa

# 2. Instalar o plugin
claude plugin install empresa

# 3. Verificar instalação
claude plugin list | grep empresa
```

Saída esperada: `empresa@4.3.2 ✓`

### Pré-requisitos

Skills core do plugin (`/matriz:contratar`, `/matriz:treinar`, `/matriz:atualizar`, `/matriz:contexto`) usam **`/pesquisa -f`** como motor padrão de pesquisa externa estruturada (ver [CLAUDE.md §6.5 Lei 3](empresa-plugin/CLAUDE.md)). Sem essa skill, esses fluxos quebram ou caem em fallback degradado (Perplexity ad-hoc sem Phase Gate, sem CRAAP scoring, sem domain filters).

**Skill obrigatória:**
- **`/pesquisa`** — funil de 3 níveis com Phase Gate ≥2 fontes independentes por fato-chave, CRAAP scoring de fontes, domain filters explícitos. Instale antes de usar o plugin empresa em produção.

### MCPs recomendados

Pra `/pesquisa` e outras skills funcionarem plenamente:
- **Perplexity** — backend de busca usado pelo `/pesquisa`
- **Firecrawl** — scraping de fontes oficiais (Receita, Meta, Hotmart)
- **Gmail / Google Calendar / Google Drive** — se agentes precisarem operar esses domínios

Sem esses MCPs algumas skills ficam limitadas. Sem `/pesquisa`, contratações usam pesquisa degradada.

---

## Atualização

Quando há versão nova publicada (ver [CHANGELOG](empresa-plugin/CHANGELOG.md)):

```
/plugin marketplace update thaleslaray-matriz
/reload-plugins
```

Os dois comandos são **slash commands** dentro da sessão do Claude Code — digita e dá enter. Não são shell.

Pra confirmar a versão ativa:

```bash
cat ~/.claude/plugins/marketplaces/thaleslaray-matriz/empresa-plugin/.claude-plugin/plugin.json
```

Se `"version"` não bater com o [release mais recente](https://github.com/thaleslaray/empresa/releases), o update não propagou — reinicia a sessão do Claude Code.

---

## Quick start — nova empresa em 15 min

```
/matriz:criar-empresa "nome da empresa"
```
Claude coleta dados via scan público (site, redes, landing) + perguntas pontuais ao fundador. Gera `.claude/company.md` + `brand/*.md` iniciais.

```
/matriz:contexto <caminho de material denso>
```
Ingere pesquisa de alunos, export de WhatsApp, copy antigo, analytics, transcrições de call. Enriquece `brand/` com síntese pós-scrubbing de PII.

Aceita: arquivo local, URL, pasta, ou `colar` pra texto direto.

```
/matriz:contratar "cargo que falta no time"
```
RH (LIA) infere scorecard, apresenta pro fundador validar, busca skills herdáveis, pesquisa gaps, cria SKILL.md + agent.md + entry em `employees.json`.

**Importante em v4.0.3:** há 4 `AskUserQuestion` críticos durante o fluxo onde o fundador valida. Mesmo em auto mode, são bloqueados estruturalmente por hook mecânico (não podem ser pulados).

---

## Skills principais

| Skill | Pra quê |
|---|---|
| `/matriz:admin` | Hub de navegação entre empresas — entra na ativa, mostra dashboard |
| `/matriz:criar-empresa` | Fundação — scan público + perguntas pro brand/ inicial |
| `/matriz:contexto` | Ingere material denso (WhatsApp, pesquisa, copy) → destila em brand/ |
| `/matriz:contratar` | RH contrata especialista via scorecard-first |
| `/matriz:onboarding` | Valida ferramentas que o novo especialista precisa operar |
| `/matriz:diagnostico` | Identifica gaps estruturais do time |
| `/matriz:status` | Snapshot do time — quem faz o quê, alertas ativos |
| `/matriz:ops` | Painel operacional — tracking, contas, métricas |
| `/matriz:treinar` | Incrementa caderno privado de um agente específico |
| `/matriz:atualizar` | Revalida `brand/` contra fontes oficiais (docs, changelog, gov.br) |
| `/matriz:feedback` | Captura feedback do plugin + fix on-the-spot (para devs do plugin) |

Lista completa em `empresa-plugin/skills/`.

---

## Estrutura de uma empresa criada

```
~/workspace/companies/{slug}/
├── .claude/
│   ├── company.md              ← identidade + bylaws
│   ├── brand/                  ← biblioteca pública (todo agente consulta)
│   │   ├── voice.md
│   │   ├── audience.md
│   │   ├── products.md
│   │   ├── stack.md
│   │   ├── founder.md
│   │   ├── team.md             ← time humano real
│   │   └── learnings.md        ← append-only
│   ├── agents/                 ← crachás dos especialistas
│   │   └── {id}.md
│   ├── skills/                 ← skill de cada especialista
│   │   └── {id}/
│   │       ├── SKILL.md
│   │       └── references/
│   ├── employees.json          ← registro do time de IA
│   ├── ops/                    ← estado operacional vivo
│   └── agent-memory/           ← caderno privado de cada agente
├── CLAUDE.md                   ← regras da empresa
└── .git/                       ← histórico como livro caixa
```

---

## Filosofia

- **Skin in the game:** cada agente tem checklist de entrega verificável + hook SubagentStop que impede entrega sem compliance
- **Brand-first:** antes de qualquer trabalho criativo/estratégico, agente lê `brand/`. Sem isso, resposta é genérica
- **Git como histórico:** toda alteração em `.claude/` vira commit. `git log` conta a história da empresa
- **Human-in-the-loop inviolável:** decisões críticas (contratação, mudança estrutural) exigem fundador, mesmo em auto mode
- **Corpus histórico ≠ uso atual:** menção a uma ferramenta num WhatsApp de 2024 não prova uso hoje — ingestão marca explicitamente

---

## Dogfood

O próprio plugin é desenvolvido dogfooding a si mesmo. O repo `github.com/thaleslaray/empresa` tem 2 camadas:

- **`empresa-plugin/`** — código do plugin (skills, agents, hooks, scripts)
- **`empresa-plugin/docs/feedback.md`** — inbox de feedback capturado em uso real, resolvido via `/matriz:feedback` no próprio plugin

Fluxo de contribuição:
1. Rodando empresa real, sente fricção
2. `/matriz:feedback "descrição"` captura
3. Fix on-the-spot roda eval antes de commitar
4. Versão bumped + push → próxima `/plugin marketplace update` pega

Ver [ARCHITECTURE.md](empresa-plugin/ARCHITECTURE.md) pra detalhes do dev loop.

---

## Docs

- **[empresa-plugin/CLAUDE.md](empresa-plugin/CLAUDE.md)** — regras operacionais aplicadas em toda sessão
- **[empresa-plugin/ARCHITECTURE.md](empresa-plugin/ARCHITECTURE.md)** — arquitetura, dev loop, padrão atomic-reference commits
- **[empresa-plugin/CHANGELOG.md](empresa-plugin/CHANGELOG.md)** — histórico completo de versões
- **[empresa-plugin/CONNECTORS.md](empresa-plugin/CONNECTORS.md)** — mapeamento de placeholders `~~` pra MCPs reais

---

## Autor

[Thales Laray](https://github.com/thaleslaray) · [thales@laray.com.br](mailto:thales@laray.com.br)
