---
name: exportar
description: >
  Exporta uma empresa (inteira, só brand ou um funcionário) em arquivo tar.gz
  self-describing (via manifest.json). Usado pra compartilhar empresa completa
  com outras pessoas, criar template de brand pra nova empresa, ou transferir
  expertise de cargo entre empresas. Complementa /matriz:importar.

  TRIGGER when: "exportar empresa", "salvar empresa em arquivo", "mandar essa
  empresa pra alguém", "template do brand", "exportar funcionário", "transferir
  Renata pra outra empresa".

  DO NOT TRIGGER when: user quer backup (isso é git push), user quer compartilhar
  com colaborador na MESMA empresa (isso é git clone + push/pull).
user-invocable: true
disable-model-invocation: true
argument-hint: "[empresa] [funcionario — opcional]"
---

# /matriz:exportar

Gera arquivo `.tar.gz` autocontido pra levar empresa/brand/funcionário pra outro
contexto. Cada export tem um `manifest.json` no topo que identifica o tipo e
permite importação sem adivinhação.

## Paths fixos

```
COMPANIES_DIR = ~/workspace/companies/
EXPORTS_DIR   = ~/workspace/exports/   (criado se não existir)
```

## Quando usar

- Quer mandar uma empresa inteira pra sócio/cliente usar na máquina dele
- Tem empresa com brand foda, quer usar como base pra nova empresa
- Renata (Meta Ads) virou fera na empresa A, quer clonar na empresa B

## Quando NÃO usar

- Backup: use `git push` (cada empresa é repo git)
- Colaboração na mesma empresa: use `git clone` + push/pull
- Migração da mesma empresa entre suas máquinas: git clone

---

## Fluxo

### Fase 0 — Garantir exports dir

```bash
mkdir -p ~/workspace/exports
```

### Fase 1 — Escolher modo

`AskUserQuestion`:

```
O que quer exportar?
  1. Empresa completa     (tudo, pra enviar pra outra pessoa)
  2. Brand/foundation     (template pra nova empresa)
  3. Funcionário          (expertise portátil pra outra empresa)
```

### Fase 2 — Escolher empresa (sempre)

Listar empresas em `~/workspace/companies/`:

```bash
ls -1 ~/workspace/companies/
```

`AskUserQuestion` com a lista. Se vazia, avisar:

```
Nenhuma empresa em ~/workspace/companies/. Crie uma via /matriz:criar-empresa.
```

E encerrar.

### Fase 3 — Execução por modo

#### Modo 1 — Empresa completa

**3.1 Identificar arquivos sensíveis:**

```bash
EMPRESA_PATH=~/workspace/companies/{slug}
SENSITIVE_FILES=""
[ -f "$EMPRESA_PATH/.claude/ops/accounts.yaml" ] && SENSITIVE_FILES+="ops/accounts.yaml "
[ -f "$EMPRESA_PATH/.env" ] && SENSITIVE_FILES+=".env "
[ -f "$EMPRESA_PATH/.mcp.json" ] && SENSITIVE_FILES+=".mcp.json "
# qualquer outro .env*
```

**3.2 Se houver sensíveis, perguntar:**

```
⚠️ Estes arquivos podem ter secrets (tokens, API keys):
  - ops/accounts.yaml
  - .env

O que fazer no export?
  1. Incluir todos    (sem sanitização — destino vai ver os secrets)
  2. Remover todos    (destino vai precisar reconfigurar)
  3. Escolher um por um
```

Registrar a decisão pra colocar no `manifest.json` (`sanitized_fields`).

**3.3 Criar estrutura temporária:**

```bash
TMP_DIR=$(mktemp -d)
mkdir -p "$TMP_DIR/content"
cp -r "$EMPRESA_PATH"/* "$TMP_DIR/content/"

# Remover arquivos sanitizados
for file in ${SANITIZED_FILES}; do
  rm -f "$TMP_DIR/content/$file"
done

# Remover .git se existir (destino vai fazer git init próprio)
rm -rf "$TMP_DIR/content/.git"
```

**3.4 Criar manifest.json:**

```json
{
  "type": "empresa-completa",
  "source": "{slug-original}",
  "source_version": "{versao-do-plugin-na-origem}",
  "exported_at": "{ISO 8601 timestamp}",
  "sanitized_fields": ["ops/accounts.yaml", ".env"],
  "description": "Export da empresa {slug} completa"
}
```

Ler versão do plugin de `${PLUGIN_DEV}/.claude-plugin/plugin.json`.

**3.5 Empacotar:**

```bash
FILENAME="{slug}-empresa-completa-$(date +%F).tar.gz"
cd "$TMP_DIR"
tar czf ~/workspace/exports/"$FILENAME" manifest.json content/
rm -rf "$TMP_DIR"
```

**3.6 Reportar:**

```
✅ Exportado: ~/workspace/exports/{FILENAME}
   Tamanho: {du -h}
   Sanitizados: {list ou "nenhum"}

Pra importar em outra máquina:
  /matriz:importar {FILENAME}

⚠️ Se sanitizou arquivos, o destino vai precisar reconfigurar:
  {list dos sanitizados}
```

#### Modo 2 — Brand/foundation

Mais simples — sem sanitização (brand é público por natureza).

**3.1 Criar estrutura:**

```bash
TMP_DIR=$(mktemp -d)
mkdir -p "$TMP_DIR/content/brand"
EMPRESA_PATH=~/workspace/companies/{slug}

# Copiar só brand files + company.md
cp "$EMPRESA_PATH/.claude/company.md" "$TMP_DIR/content/" 2>/dev/null
cp -r "$EMPRESA_PATH/.claude/brand/"* "$TMP_DIR/content/brand/" 2>/dev/null
```

**3.2 Manifest:**

```json
{
  "type": "empresa-brand-template",
  "source": "{slug}",
  "source_version": "{versao}",
  "exported_at": "{timestamp}",
  "description": "Template de brand de {slug}"
}
```

**3.3 Empacotar:**

```bash
FILENAME="{slug}-brand-$(date +%F).tar.gz"
tar czf ~/workspace/exports/"$FILENAME" -C "$TMP_DIR" manifest.json content/
rm -rf "$TMP_DIR"
```

**3.4 Reportar:**

```
✅ Template de brand exportado: ~/workspace/exports/{FILENAME}

Pra usar como base de nova empresa:
  /matriz:importar {FILENAME}
```

#### Modo 3 — Funcionário

**3.1 Escolher funcionário:**

```bash
# Ler employees.json da empresa selecionada
cat ~/workspace/companies/{slug}/.claude/employees.json | jq '.employees[] | .id'
```

`AskUserQuestion` com lista de funcionários.

**3.2 Identificar arquivos do funcionário:**

```
agents/{id}.md
skills/{id}-*/   (se houver skills customizadas)
agent-memory/{id}/research/*   (pesquisa de mercado, best practices — NÃO interactions)
```

**3.3 Copiar pro temp, SEM refs contextuais:**

```bash
TMP_DIR=$(mktemp -d)
mkdir -p "$TMP_DIR/content/agents" "$TMP_DIR/content/skills"
EMPRESA=~/workspace/companies/{empresa-slug}

# Agent file
cp "$EMPRESA/.claude/agents/{id}.md" "$TMP_DIR/content/agents/"

# Skills customizadas (se existirem)
for skill_dir in "$EMPRESA/.claude/skills/{id}-"*; do
  [ -d "$skill_dir" ] && cp -r "$skill_dir" "$TMP_DIR/content/skills/"
done

# Research only (NÃO team.md, NÃO interactions)
if [ -d "$EMPRESA/.claude/agent-memory/{id}/research" ]; then
  mkdir -p "$TMP_DIR/content/research"
  cp -r "$EMPRESA/.claude/agent-memory/{id}/research/"* "$TMP_DIR/content/research/"
fi
```

**3.4 Manifest:**

```json
{
  "type": "funcionario-portatil",
  "source_empresa": "{empresa-slug}",
  "source_funcionario": "{id}",
  "source_version": "{versao}",
  "exported_at": "{timestamp}",
  "description": "Funcionário {id} de {empresa-slug} pronto pra onboarding em outra empresa"
}
```

**3.5 Empacotar:**

```bash
FILENAME="{empresa}-{id}-funcionario-$(date +%F).tar.gz"
tar czf ~/workspace/exports/"$FILENAME" -C "$TMP_DIR" manifest.json content/
rm -rf "$TMP_DIR"
```

**3.6 Reportar:**

```
✅ Funcionário {id} exportado: ~/workspace/exports/{FILENAME}

Pra contratar em outra empresa:
  /matriz:importar {FILENAME}

Ao importar, automaticamente vai rodar /matriz:onboarding pra integrar o
funcionário no time e brand da empresa destino.
```

---

## Tratamento de erros

### Empresa não existe

Se user passou slug inexistente como argumento:

```
⚠️ Empresa '{slug}' não encontrada em ~/workspace/companies/.
   Empresas disponíveis: {lista}
```

### Disk full

Se `tar czf` falhar:

```
⚠️ Falha ao criar arquivo. Verifique espaço em disco em ~/workspace/exports/.
```

### Exports dir não escreve

```
⚠️ Sem permissão de escrita em ~/workspace/exports/. Verifique permissões.
```

---

## Regras de ouro

1. **Sempre tar.gz com manifest.json no topo** — formato self-describing, importar não adivinha
2. **Empresa completa pergunta sobre sensíveis** — nunca automatizar sanitização, user decide
3. **Brand é público** — sem perguntas, exporta direto
4. **Funcionário NÃO leva team/interactions** — só agent + skills + research de mercado
5. **NUNCA inclui `.git/`** — destino faz init próprio
6. **Filename inclui tipo + data** — `{slug}-{tipo}-{YYYY-MM-DD}.tar.gz`
7. **Reportar path final + comando de importação** — user sabe o que fazer depois

---

## Exemplos de output esperados

```
~/workspace/exports/
├── iautomate-empresa-completa-2026-04-18.tar.gz
├── iautomate-brand-2026-04-18.tar.gz
└── iautomate-renata-funcionario-2026-04-18.tar.gz
```

Cada um importável via `/matriz:importar {caminho}`.

## Output esperado

Apos invocacao bem-sucedida:

### Modo Empresa Completa
```
✅ Exportado: ~/workspace/exports/iautomate-empresa-completa-2026-04-20.tar.gz
   Tamanho: 2.4MB
   Arquivos: 47
   Sanitizados: ops/accounts.yaml (tokens removidos), .env (vars removidas)

Para importar em outra máquina:
  /matriz:importar ~/workspace/exports/iautomate-empresa-completa-2026-04-20.tar.gz

⚠️ Destino precisará reconfigurar:
  - ops/accounts.yaml (tokens de plataformas)
  - .env (variaveis de ambiente)
```

### Modo Brand/Foundation
```
✅ Template de brand exportado: ~/workspace/exports/iautomate-brand-2026-04-20.tar.gz
   Tamanho: 124KB
   Arquivos: 6 (company.md + brand/*)

Para usar como base de nova empresa:
  /matriz:importar ~/workspace/exports/iautomate-brand-2026-04-20.tar.gz
```

### Modo Funcionário
```
✅ Funcionário renata exportado: ~/workspace/exports/iautomate-renata-funcionario-2026-04-20.tar.gz
   Tamanho: 88KB
   Arquivos: agent + 2 skills + research (3 files)

Para contratar em outra empresa:
  /matriz:importar ~/workspace/exports/iautomate-renata-funcionario-2026-04-20.tar.gz

Ao importar, automaticamente rodará /matriz:onboarding para integrar
renata ao brand e time da empresa destino.
```

### Arquivo gerado — estrutura interna

Todos os exports seguem o mesmo formato tar.gz:

```
iautomate-*.tar.gz
├── manifest.json              # Metadata: type, source, version, timestamp
└── content/                   # Arquivos reais
    ├── company.md             # (empresa-completa + brand)
    ├── brand/                 # (empresa-completa + brand)
    ├── agents/                # (so empresa-completa e funcionario)
    ├── skills/                # (so empresa-completa e funcionario)
    ├── ops/                   # (so empresa-completa, com sanitizados removidos)
    └── ...
```

O `manifest.json` e self-describing:
```json
{
  "type": "empresa-completa | empresa-brand-template | funcionario-portatil",
  "source": "iautomate",
  "source_version": "3.13.0",
  "exported_at": "2026-04-20T14:30:00Z",
  "sanitized_fields": ["ops/accounts.yaml", ".env"],
  "description": "..."
}
```

Permite que `/matriz:importar` detecte o tipo automaticamente sem adivinhação.
