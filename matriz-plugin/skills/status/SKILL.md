---
name: status
description: >
  Mostra snapshot do time da empresa — lista de funcionarios ativos com cargos,
  especialidades, tier de modelo e status. Inclui tambem arquivados (demitidos)
  e versao do plugin matriz. Read-only, zero mudancas de estado.

  TRIGGER when: "quem ta no time?", "mostra o time", "status dos funcionarios",
  "quem ta disponivel?", "lista contratados", "quem foi contratado recentemente?",
  "ver estado atual da empresa", "versao do plugin", "status geral".

  DO NOT TRIGGER when: user quer metricas operacionais do negocio (use /matriz:ops),
  avaliar qualidade de um agent (use /matriz:avaliar), gerenciar multiplas
  empresas (use /matriz:admin), ou fazer diagnostico estrategico (use
  /matriz:diagnostico).
user-invocable: true
argument-hint: "[--full | --active | --archived | --cargo <nome>]"
---

# /matriz:status

Snapshot read-only do time da empresa atual. Serve como "dashboard" rapido
pra fundador saber quem esta contratado, quem esta em onboarding, e qual versao
do plugin esta rodando.

## Quando usar

- **Inicio de sessao** — checar estado atual da empresa antes de delegar trabalho
- **Apos /matriz:contratar** — confirmar que novo funcionario foi registrado
- **Apos /matriz:onboarding** — validar mudanca de status "onboarding" → "active"
- **Debug** — ver se employees.json esta coerente com arquivos agents/

## Paths fixos

```
COMPANY_MD      = .claude/company.md
EMPLOYEES       = .claude/employees.json
EMPLOYEES_ARCH  = .claude/employees-archive.json  (opcional, demitidos)
PLUGIN_JSON     = ${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json
```

## Argumentos opcionais

| Flag | Efeito |
|------|--------|
| (sem flag) | Lista ativos + arquivados resumido |
| `--full` | Inclui todos detalhes (bio, tools, contratacao, custo) |
| `--active` | Apenas funcionarios ativos (ignora arquivados) |
| `--archived` | Apenas arquivados |
| `--cargo <nome>` | Filtra por cargo especifico |

## Fluxo

### Fase 1 — Verificar estado da empresa

Checar se os arquivos essenciais existem:

```bash
[ -f .claude/company.md ] && [ -f .claude/employees.json ]
```

**Se NAO existem:**

```
⚠️ Nenhuma empresa configurada neste diretorio.

Possiveis acoes:
  1. Criar empresa nova: /matriz:criar-empresa "<nome>"
  2. Entrar em empresa existente: /matriz:admin
```

Encerrar.

### Fase 2 — Carregar dados

```bash
COMPANY=$(jq -r '.name' .claude/company.md 2>/dev/null || head -1 .claude/company.md)
SECTOR=$(jq -r '.sector // empty' .claude/company.md)
EMPLOYEES=$(jq '.employees' .claude/employees.json)
```

Se `employees-archive.json` existir, carregar tambem.

### Fase 3 — Verificar versao do plugin

```bash
PLUGIN_VERSION=$(jq -r '.version' ${CLAUDE_PLUGIN_ROOT}/.claude-plugin/plugin.json)

# Check versao remota (se possivel)
REMOTE_VERSION=$(claude plugins list 2>/dev/null \
  | grep -A1 "empresa@thaleslaray-matriz" \
  | grep -oE "v[0-9]+\.[0-9]+\.[0-9]+")
```

Estados possiveis:
- **Atualizado:** versao local == remota
- **Desatualizado:** versao local < remota (sugerir update)
- **Nao verificavel:** claude plugins nao respondeu (mostrar so local)

### Fase 4 — Apresentar snapshot

**Formato padrao (sem flags):**

```
📋 {COMPANY} ({SECTOR})
   Plugin: empresa v{version} ({status})

👥 Time ativo ({N} funcionarios):

| Nome    | Cargo           | Especialidade    | Seniority | Tier          | Status     |
|---------|-----------------|------------------|-----------|---------------|------------|
| LIA     | Diretora RH     | hiring-pipeline  | diretor   | best (opus)   | active     |
| Renata  | Meta Ads Mgr    | paid-social      | pleno     | std (sonnet)  | active     |
| Felipe  | Copywriter      | direct-response  | junior    | fast (haiku)  | onboarding |

🗂️ Arquivados ({M}):

| Nome    | Cargo           | Demitido em | Motivo             |
|---------|-----------------|-------------|--------------------|
| Joao    | SEO Specialist  | 2026-03-15  | reestruturacao     |
```

**Formato `--full`:**

Inclui ainda, pra cada funcionario:
- Bio resumida (primeiras 2 linhas do agent.md)
- Tools declaradas no frontmatter
- Data de contratacao
- Eval score (se tiver historico em agent-memory/{id}/eval-*.json)
- Custo estimado acumulado (se tracking habilitado)

### Fase 5 — Sugestoes contextuais

Baseado no estado do time, oferecer proximos passos:

**Se time so tem RH (LIA):**
```
💡 Time ainda pequeno. Sugestoes:
  - /matriz:diagnostico  - identifica o que contratar primeiro
  - /matriz:contratar <cargo>  - contrata especialista especifico
```

**Se alguem esta em "onboarding":**
```
⚠️ {N} funcionario(s) em onboarding (nao totalmente ativos):
  - Renata (contratada ha 2 dias)
  - Felipe (contratado ha 1 dia)

Complete o onboarding com: /matriz:onboarding <id>
```

**Se tem arquivados:**
```
💡 {M} funcionario(s) arquivado(s). Pra recontratar alguem:
  "recontratar joao"  (ou /matriz:contratar --from-archive joao)
```

**Se plugin desatualizado:**
```
⚠️ Plugin matriz v{local} desatualizado (remoto: v{remote})
   Atualizar: /plugin marketplace update thaleslaray-matriz
```

## Edge cases

### employees.json corrompido

Se `jq` nao consegue parsear:
```
⚠️ .claude/employees.json esta invalido (JSON malformado).
Tente restaurar do git: git checkout .claude/employees.json
```

### Agent file faltando pra funcionario

Se employees.json lista "Renata" mas `.claude/agents/renata.md` nao existe:
```
⚠️ Inconsistencia detectada:
   - employees.json lista: renata
   - .claude/agents/renata.md: NAO EXISTE

Possiveis causas:
  - Arquivo deletado acidentalmente (git checkout recupera)
  - Importacao incompleta (rode /matriz:importar de novo)
```

### Empresa sem ops/ ou brand/ completos

Mostrar warning leve mas nao bloquear:
```
ℹ️ Empresa incompleta — faltam:
   - .claude/brand/voice.md (rode /matriz:criar-empresa pra completar)
   - .claude/ops/accounts.yaml (rode /matriz:contratar tracking-specialist)
```

## Regras de ouro

1. **Read-only sempre** — status nunca muda estado, nunca commita
2. **Falhar gracioso** — se falta arquivo, mostra mensagem util ao inves de erro
3. **Contexto acionavel** — toda saida termina com sugestao do que fazer proximo
4. **Respeitar filtros** — `--active`/`--archived`/`--cargo` nao sao cosmetic, mudam o conteudo
5. **Zero dependencia externa** — so usa `jq`, `head`, `grep`, coisas basicas do shell

## Integracao com outras skills

Skills que invocam `/matriz:status` internamente:

- **`/matriz:admin`** — apos entrar numa empresa, exibe status como parte do contexto
- **`/matriz:contratar`** — apos commit, mostra status pra confirmar adicao
- **`/matriz:onboarding`** — ao final, mostra status com funcionario "active"

Quando chamada por outra skill, formato pode ser reduzido (so tabela principal)
via flag interna `--compact` (nao exposta ao user diretamente).

## Output estruturado (opcional, pra automacao)

Passando `--json`, retorna em vez de tabela:

```json
{
  "company": {"name": "Iautomate", "sector": "SaaS"},
  "plugin": {"version": "3.12.1", "status": "atualizado"},
  "employees_active": [
    {"id": "lia", "cargo": "RH", "seniority": "diretor", "tier": "opus", "status": "active"},
    ...
  ],
  "employees_archived": [...],
  "warnings": [
    "renata esta em status onboarding ha 7 dias"
  ]
}
```

Uso: outras skills consomem programaticamente quando precisam do state atual.
