---
name: importar
description: >
  Importa empresa, brand ou funcionário a partir de arquivo .tar.gz gerado por
  /matriz:exportar. Detecta automaticamente o tipo via manifest.json e roteia
  pro fluxo correto: cria empresa nova, usa brand como template pra nova empresa,
  ou contrata funcionário + invoca onboarding automático.

  TRIGGER when: "importar arquivo .tar.gz", "receber empresa de alguém", "usar
  esse template de brand", "contratar Renata na outra empresa", "restaurar
  empresa de export".

  DO NOT TRIGGER when: user quer clonar repo git (isso é git clone), quer criar
  empresa do zero (isso é /matriz:criar-empresa).
user-invocable: true
disable-model-invocation: true
argument-hint: "[caminho-do-arquivo.tar.gz]"
---

# /matriz:importar

Importa arquivo `.tar.gz` gerado via `/matriz:exportar`. Lê `manifest.json`
embutido pra decidir o fluxo — zero adivinhação do usuário.

## Paths fixos

```
COMPANIES_DIR = ~/workspace/companies/
EXPORTS_DIR   = ~/workspace/exports/
```

## Quando usar

- Alguém te mandou uma empresa exportada — quer rodar na tua máquina
- Tem um template de brand que quer usar como base de nova empresa
- Tem um funcionário (tipo "Renata" do sócio) que quer contratar na tua empresa

## Quando NÃO usar

- Criar empresa do zero sem template: use `/matriz:criar-empresa`
- Clonar repo git de colaborador: use `git clone` direto
- Restaurar empresa após deletar acidentalmente: use `git clone` do remote

---

## Fluxo

### Fase 1 — Obter arquivo

Se argumento foi passado (ex: `/matriz:importar ~/Downloads/arquivo.tar.gz`):
- Usar esse caminho diretamente

Se não:
- Listar arquivos em `~/workspace/exports/` via `ls -1t`
- `AskUserQuestion`:

```
Qual arquivo importar?
  1. iautomate-empresa-completa-2026-04-18.tar.gz
  2. iautomate-brand-2026-04-18.tar.gz
  3. iautomate-renata-funcionario-2026-04-18.tar.gz
  [... ou outro path — eu digito]
```

### Fase 2 — Extrair + ler manifest

```bash
TMP_DIR=$(mktemp -d)
tar xzf "$ARQUIVO" -C "$TMP_DIR"

# Validar manifest existe
if [ ! -f "$TMP_DIR/manifest.json" ]; then
  echo "⚠️ Arquivo inválido: manifest.json não encontrado."
  rm -rf "$TMP_DIR"
  # encerrar
fi

MANIFEST=$(cat "$TMP_DIR/manifest.json")
TYPE=$(echo "$MANIFEST" | jq -r '.type')
SOURCE=$(echo "$MANIFEST" | jq -r '.source // .source_empresa')
VERSION=$(echo "$MANIFEST" | jq -r '.source_version')
SANITIZED=$(echo "$MANIFEST" | jq -r '.sanitized_fields // []')
```

### Fase 3 — Mostrar resumo do que vai ser importado

```
📦 Detectei:
   Type: {type}
   Origem: {source}
   Versão do plugin na origem: {version}
   Exportado em: {exported_at}
   
   {se type=empresa-completa E sanitized não vazio:}
   ⚠️ Sanitizados na origem (vai precisar reconfigurar):
      - ops/accounts.yaml
      - .env
```

### Fase 4 — Rotear por type

Usar `AskUserQuestion` pra confirmar intenção antes de mexer em disco.

---

### Rota A — type = empresa-completa

**A.1 Pedir slug destino:**

```
Qual slug pra essa empresa na tua máquina?
(vai nascer em ~/workspace/companies/{slug}/)

Sugestão baseada na origem: "{source}"
```

`AskUserQuestion` com input livre, sugerindo source como default.

**A.2 Validar slug não existe:**

```bash
if [ -d ~/workspace/companies/$SLUG ]; then
  # Empresa já existe — perguntar
  AskUserQuestion:
    1. Cancelar importação
    2. Escolher outro slug
    3. Sobrescrever (move a atual pra ~/workspace/companies/.archive-$SLUG-{data})
fi
```

**A.3 Garantir workspace bootstrap:**

```bash
mkdir -p ~/workspace/companies
```

**A.4 Copiar content pro destino:**

```bash
DEST=~/workspace/companies/$SLUG
mkdir -p "$DEST"
cp -r "$TMP_DIR/content/"* "$DEST/"
```

**A.5 Git init no destino:**

```bash
cd "$DEST"
git init
git add -A
git commit -m "chore: import empresa de export {source}"
```

**A.6 Reportar:**

```
✅ Empresa '{SLUG}' importada em ~/workspace/companies/{SLUG}/

{se havia sanitized_fields:}
⚠️ Próximos passos — reconfigure os arquivos que vieram sanitizados:
   - ops/accounts.yaml  (conecte suas contas de plataformas)
   - .env                (variáveis de ambiente locais)

Pra começar a usar:
   /matriz:admin {SLUG}
```

**A.7 Cleanup:**

```bash
rm -rf "$TMP_DIR"
```

---

### Rota B — type = empresa-brand-template

**B.1 Confirmar uso como template:**

```
Vou criar uma empresa nova usando esse brand como ponto de partida.
Qual nome da nova empresa?
```

`AskUserQuestion` com input livre.

**B.2 Bootstrap workspace se precisar:**

```bash
mkdir -p ~/workspace/companies
```

**B.3 Invocar /matriz:criar-empresa mas injetando brand:**

Este é o caso especial — a skill `/matriz:criar-empresa` normalmente entrevista
ou escaneia pra gerar brand. Aqui a gente injeta o brand importado e pula essa
parte.

Opções de implementação:
- **Opção 1:** Copiar os arquivos brand/* pra ~/workspace/companies/{novo-slug}/.claude/brand/
  antes de invocar criar-empresa, e criar-empresa detecta que brand já existe via Step 0b
- **Opção 2:** Invocar criar-empresa passando flag (não suportado hoje — seria extensão futura)

Seguir **Opção 1** por enquanto:

```bash
NOVA_SLUG=$(slug "{nome da nova empresa}")
mkdir -p ~/workspace/companies/$NOVA_SLUG/.claude/brand
cp "$TMP_DIR/content/company.md" ~/workspace/companies/$NOVA_SLUG/.claude/
cp -r "$TMP_DIR/content/brand/"* ~/workspace/companies/$NOVA_SLUG/.claude/brand/

# Invocar criar-empresa — ele vai detectar que brand/ existe e pular entrevista
cd ~/workspace/companies/$NOVA_SLUG
Skill(skill="criar-empresa")  # ou invoca via prompt
```

**B.4 Reportar:**

```
✅ Brand importado em nova empresa '{NOVA_SLUG}'.
   A skill /matriz:criar-empresa foi invocada pra completar o resto:
   - RH (primeiro funcionário)
   - ops/ inicial
   - employees.json
   - git init
```

**B.5 Cleanup:**

```bash
rm -rf "$TMP_DIR"
```

---

### Rota C — type = funcionario-portatil

**C.1 Escolher empresa destino:**

```bash
ls -1 ~/workspace/companies/
```

`AskUserQuestion` com lista de empresas. Se vazia, avisar que precisa criar uma primeiro.

**C.2 Escolher nome do funcionário na empresa destino:**

```
O funcionário vinha como "{source_funcionario}". Qual nome usar aqui?
  1. Manter "{source_funcionario}"
  2. Outro nome — eu digito
```

**C.3 Validar que ID não conflita:**

```bash
EMPRESA_DEST=~/workspace/companies/{slug-destino}
if [ -f "$EMPRESA_DEST/.claude/agents/$ID.md" ]; then
  AskUserQuestion:
    1. Cancelar
    2. Sobrescrever (arquivo antigo vira backup)
    3. Escolher outro nome
fi
```

**C.4 Copiar arquivos:**

```bash
# Agent file (renomear se ID mudou)
cp "$TMP_DIR/content/agents/${source_funcionario}.md" \
   "$EMPRESA_DEST/.claude/agents/${ID}.md"

# Skills customizadas (ajustar prefixo se ID mudou)
for skill_dir in "$TMP_DIR/content/skills/${source_funcionario}-"*; do
  NEW_NAME=$(basename "$skill_dir" | sed "s|^${source_funcionario}-|${ID}-|")
  cp -r "$skill_dir" "$EMPRESA_DEST/.claude/skills/$NEW_NAME"
done

# Research (se houver)
if [ -d "$TMP_DIR/content/research" ]; then
  mkdir -p "$EMPRESA_DEST/.claude/agent-memory/$ID/research"
  cp -r "$TMP_DIR/content/research/"* \
        "$EMPRESA_DEST/.claude/agent-memory/$ID/research/"
fi
```

**C.5 Adicionar entry em employees.json da empresa destino:**

```python
import json
path = f"{EMPRESA_DEST}/.claude/employees.json"
data = json.load(open(path))
data['employees'].append({
    "id": ID,
    "name": ID.capitalize(),
    "cargo": "{extrair do agent file ou perguntar}",
    "seniority": "{extrair ou default 'pleno'}",
    "tier": "sonnet",  # default
    "model": "claude-sonnet-4-6",
    "hired_at": "YYYY-MM-DD",
    "status": "onboarding",
    "imported_from": "{source_empresa}"
})
json.dump(data, open(path, 'w'), indent=2)
```

**C.6 Invocar onboarding automaticamente:**

```
Funcionário copiado. Rodando onboarding pra integrar ele com brand e time
da empresa {slug-destino}...
```

Invocar `Skill(skill="onboarding")` com o ID do funcionário, ou orientar user a rodar:

```
/matriz:onboarding {ID}
```

**C.7 Commit + push:**

```bash
cd "$EMPRESA_DEST"
git add .claude/agents/$ID.md .claude/employees.json .claude/skills/$ID-* .claude/agent-memory/$ID/
git commit -m "feat(team): importar funcionário $ID de $source_empresa"
git push origin master 2>/dev/null || echo "⚠️ Push pulado (remote não configurado ou erro)"
```

**C.8 Reportar:**

```
✅ Funcionário '{ID}' contratado em {slug-destino}.
   Arquivos importados:
     - agents/{ID}.md
     - {N} skills customizadas
     - research/ (best practices)
   Status: onboarding

   O onboarding foi invocado — siga o fluxo pra integrar {ID} com brand e time.
```

**C.9 Cleanup:**

```bash
rm -rf "$TMP_DIR"
```

---

## Tratamento de erros

### Arquivo não existe

```
⚠️ Arquivo '{path}' não encontrado. Verifique o caminho.
```

### Arquivo corrompido / não é tar.gz

```
⚠️ Falha ao extrair. Arquivo pode estar corrompido ou não é um tar.gz válido.
```

### manifest.json ausente ou inválido

```
⚠️ Arquivo não é um export válido de /matriz:exportar — manifest.json ausente
   ou inválido. Verifique que foi gerado pela skill /matriz:exportar.
```

### Versão do plugin incompatível

Se `source_version` é major diferente do plugin atual:

```
⚠️ Export foi gerado em versão {source_version} do plugin. Você tem {current_version}.
   Mudanças de major version podem causar incompatibilidades.

Continuar? [sim/não]
```

### Tipo desconhecido

```
⚠️ Tipo '{type}' desconhecido. Tipos suportados:
   - empresa-completa
   - empresa-brand-template
   - funcionario-portatil
```

---

## Regras de ouro

1. **Ler manifest.json primeiro** — zero adivinhação do tipo
2. **Confirmar antes de sobrescrever** — nunca destruir empresa existente silenciosamente
3. **Cleanup do temp sempre** — mesmo em erro (usar trap ou finally-like)
4. **Funcionário importado → onboarding automático** — não deixar agente "órfão" no time
5. **Git init na empresa importada** — destino precisa de histórico próprio
6. **Reportar sanitizados claramente** — user destino precisa saber o que reconfigurar

---

## Estado final esperado

Após import bem-sucedido:

### Empresa completa
```
~/workspace/companies/{slug}/
├── .claude/                (todos arquivos do export)
├── .git/                   (novo repo, 1º commit: "chore: import")
└── (arquivos sanitizados faltando — user reconfigura)
```

### Brand template
```
~/workspace/companies/{nova-slug}/
├── .claude/
│   ├── company.md          (do export)
│   ├── brand/              (do export)
│   ├── agents/             (gerado por criar-empresa)
│   ├── employees.json      (gerado por criar-empresa — RH como 1º funcionário)
│   └── ops/                (gerado por criar-empresa)
└── .git/                   (inicializado por criar-empresa)
```

### Funcionário
```
~/workspace/companies/{slug-destino}/
└── .claude/
    ├── agents/{ID}.md                 (do export, renomeado se preciso)
    ├── skills/{ID}-*/                 (do export, prefixo atualizado)
    ├── agent-memory/{ID}/research/    (do export)
    ├── employees.json                 (nova entry adicionada)
    └── (onboarding vai ajustar brand refs e integrar team.md)
```
