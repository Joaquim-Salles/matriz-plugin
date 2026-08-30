# Fase 4 — Estado runtime do fundador

Move `~/.claude/empresa-ativa*` pra `matriz-ativa*` mantendo compatibilidade com sessões antigas via symlink.

## Por que symlink importa

Claude Code v2.1.x tem múltiplas sessões em paralelo. Algumas podem estar com handle aberto em `~/.claude/empresa-ativa.d/<session-uuid>` mesmo após o rename. Symlink garante que **leituras antigas continuam funcionando** sem corromper estado.

TTL sugerido: 30 dias (até 2026-05-29). Após isso, pode deletar symlinks com segurança.

## Passos

### 4a. Detectar arquivos existentes

```bash
HAS_FILE=$([ -f ~/.claude/empresa-ativa ] && echo "yes" || echo "no")
HAS_DIR=$([ -d ~/.claude/empresa-ativa.d ] && echo "yes" || echo "no")

echo "Estado runtime atual:"
echo "  ~/.claude/empresa-ativa (arquivo): $HAS_FILE"
echo "  ~/.claude/empresa-ativa.d/ (dir): $HAS_DIR"

if [ "$HAS_FILE" = "no" ] && [ "$HAS_DIR" = "no" ]; then
  echo "⏭️ Nada pra mover. Pulando Fase 4."
  exit 0
fi
```

### 4b. Mover arquivo (se existir)

```bash
if [ -f ~/.claude/empresa-ativa ]; then
  # Mover (não copiar) preserva inode pra integridade
  mv ~/.claude/empresa-ativa ~/.claude/matriz-ativa
  
  # Symlink de compat
  ln -s matriz-ativa ~/.claude/empresa-ativa
  
  echo "✓ ~/.claude/empresa-ativa → matriz-ativa (com symlink compat)"
fi
```

### 4c. Mover diretório `.d/` (se existir)

```bash
if [ -d ~/.claude/empresa-ativa.d ]; then
  mv ~/.claude/empresa-ativa.d ~/.claude/matriz-ativa.d
  ln -s matriz-ativa.d ~/.claude/empresa-ativa.d
  
  echo "✓ ~/.claude/empresa-ativa.d/ → matriz-ativa.d/ (com symlink compat)"
  
  # Listar sessões ativas no .d/
  ls -la ~/.claude/matriz-ativa.d/ 2>/dev/null | head -10
fi
```

### 4d. Validar

```bash
# Symlinks devem resolver
test -L ~/.claude/empresa-ativa && echo "✓ symlink arquivo OK"
test -L ~/.claude/empresa-ativa.d && echo "✓ symlink dir OK"

# Conteúdo legível via path antigo (compat)
cat ~/.claude/empresa-ativa 2>/dev/null && echo "✓ leitura via path antigo OK"
```

## Quando mover é seguro

- ✅ Quando não há sessões Claude Code escrevendo em `empresa-ativa.d/<uuid>` AGORA — symlink absorve race
- ⚠️ Se múltiplas sessões abertas: ideal fechar todas, mover, reabrir. Mas symlink torna isso opcional

## Quando reverter (rollback até push)

```bash
rm ~/.claude/empresa-ativa ~/.claude/empresa-ativa.d  # remove symlinks
mv ~/.claude/matriz-ativa ~/.claude/empresa-ativa
mv ~/.claude/matriz-ativa.d ~/.claude/empresa-ativa.d
```

## Pós-30 dias (cleanup futuro)

Após 2026-05-29, pode deletar symlinks de compat com segurança:

```bash
[ -L ~/.claude/empresa-ativa ] && rm ~/.claude/empresa-ativa
[ -L ~/.claude/empresa-ativa.d ] && rm ~/.claude/empresa-ativa.d
```

Adicionar lembrete na agenda do fundador pra ele decidir cleanup ou manter.
