# Fase 5 — Atualizar workspaces existentes

Workspaces (`~/workspace/companies/*` + `~/workspace/personal/*`) podem conter referências hardcoded a `/matriz:X` em CLAUDE.md ou outros arquivos. Essas referências guiam comportamento futuro do Claude — precisam virar `/matriz:X`.

**Não renomear** estrutura interna das empresas. Só atualizar referências ao namespace do plugin.

## Passos

### 5a. Listar workspaces existentes

```bash
WORKSPACES=$(ls -d ~/workspace/companies/*/ ~/workspace/personal/*/ 2>/dev/null)
echo "Workspaces detectados:"
echo "$WORKSPACES" | while read ws; do
  [ -d "$ws/.claude" ] && echo "  ✓ $ws (.claude existe)" || echo "  - $ws (sem .claude)"
done
```

### 5b. Inventário de referências por workspace

```bash
echo "$WORKSPACES" | while read ws; do
  if [ -d "$ws/.claude" ]; then
    count=$(grep -r "empresa:" "$ws/.claude" --include="*.md" 2>/dev/null | wc -l | tr -d ' ')
    name=$(basename "$ws")
    echo "  $name: $count referências"
  fi
done
```

### 5c. HITL — confirmação de aplicação em massa

Mostrar tabela:

```
Workspace               | Refs encontradas | Tipo
------------------------+------------------+--------
companies/iautomate/    | 12               | comercial
companies/escola-auto/  | 8                | comercial
personal/thales/        | 47               | EUpresa
```

`AskUserQuestion`:

```
Atualizar todas referências '/matriz:X' → '/matriz:X' nos workspaces?
  1. Sim, atualizar todos (Recommended)
  2. Atualizar só EUpresa pessoal (skip comerciais por ora)
  3. Atualizar só comerciais (skip EUpresa)
  4. Pular fase — atualizar manualmente quando entrar em cada workspace
```

### 5d. Aplicar substituições (modo "Sim, atualizar todos")

```bash
for ws in $WORKSPACES; do
  if [ -d "$ws/.claude" ]; then
    name=$(basename "$ws")
    
    # Backup do .claude do workspace ANTES de mexer
    if cd "$ws" 2>/dev/null && git status &>/dev/null; then
      # Se workspace tem git, criar branch de backup
      git checkout -b backup/pre-matriz-rename-$(date +%Y%m%d) 2>/dev/null
      git checkout master 2>/dev/null || git checkout main 2>/dev/null
    fi
    
    # Aplicar substituição
    find "$ws/.claude" -type f -name "*.md" -exec sed -i '' 's|/matriz:|/matriz:|g' {} +
    
    echo "✓ $name atualizado"
  fi
done
```

### 5e. Commit em cada workspace (se for repo git)

```bash
for ws in $WORKSPACES; do
  if cd "$ws" 2>/dev/null && git status &>/dev/null; then
    if ! git diff --quiet; then
      git add .claude/
      git commit -m "chore: atualizar refs /matriz: → /matriz: (plugin renomeado v5.0.0)" 2>/dev/null
      git push 2>/dev/null  # se remote configurado
    fi
  fi
done
```

## Edge cases

### Workspace sem `.claude/`

Pular silenciosamente. Pode ser pasta vazia ou estrutura legada.

### Workspace com remote não configurado

`git push` falha. Não bloqueia — só commit local. Reportar pra fundador.

### Conflito por edição manual concorrente

Se houver mudanças não commitadas no workspace antes de rodar Fase 5: encerrar e instruir commit manual antes.

## Reverter (até push do plugin)

```bash
for ws in $WORKSPACES; do
  if cd "$ws" && git log --oneline -1 | grep -q "matriz"; then
    git revert HEAD --no-edit
  fi
done
```
