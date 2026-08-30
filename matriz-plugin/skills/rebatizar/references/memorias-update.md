# Fase 6 — Atualizar memórias do fundador

Atualiza `~/.claude/projects/-Users-thaleslaray-code-projetos/memory/` (MEMORY.md + arquivos individuais) trocando referências ao namespace `empresa:` por `matriz:` — preservando o conceito "empresa" quando aparece como vocabulário.

## Por que esta fase é delicada

Memórias contêm tanto **referências ao plugin** quanto **referências a empresas reais** (Automatize, Escola, Estilorio). Substituição automática burra trocaria as duas. Precisa filtrar:

- `/matriz:` (namespace) → `/matriz:` ✅ trocar
- `plugin matriz` → `plugin matriz` ✅ trocar
- `empresa Automatize`, `empresa Escola` ❌ NÃO trocar
- `EUpresa`, `EUpresas` ❌ NÃO trocar (conceito distinto)
- `criar empresa` (verbo + substantivo) ❌ NÃO trocar

## Passos

### 6a. Inventário de hits

```bash
MEMORY_DIR=~/.claude/projects/-Users-thaleslaray-code-projetos/memory

echo "Hits em arquivos de memória:"
grep -rn "empresa" "$MEMORY_DIR" --include="*.md" | head -30
```

### 6b. Categorizar hits

Classificar cada match em 3 buckets:

1. **Namespace certo** (trocar): `/matriz:`, `plugin matriz`, `thaleslaray-matriz`
2. **Conceito** (preservar): `empresa Automatize`, `da empresa`, `criar empresa`, `EUpresa`
3. **Ambíguo** (HITL): casos que não cabem nos 2 acima

```bash
# Padrões SEGUROS pra trocar
SAFE_PATTERNS='/matriz:|plugin matriz|thaleslaray-matriz|matriz-plugin|/empresa\b'

# Listar hits seguros
grep -rn -E "$SAFE_PATTERNS" "$MEMORY_DIR" --include="*.md" > /tmp/memoria-hits-safe.txt
wc -l /tmp/memoria-hits-safe.txt
```

### 6c. HITL — apresentar e confirmar

```
Encontrei N hits em memória que vou trocar (namespace seguro):

[mostrar /tmp/memoria-hits-safe.txt]

Encontrei M hits que vou DEIXAR como estão (conceito de empresa real):

[exemplo: 'empresa Automatize gerencia 3 produtos']

Confirma aplicar?
  1. Sim aplicar
  2. Mostrar diff completo antes
  3. Pular fase 6 (atualizar manualmente quando lembrar)
```

### 6d. Aplicar substituições contextuais

```bash
# Substituições só nos padrões seguros
find "$MEMORY_DIR" -type f -name "*.md" | while read f; do
  sed -i '' \
    -e 's|/matriz:|/matriz:|g' \
    -e 's|plugin matriz|plugin matriz|g' \
    -e 's|thaleslaray-matriz|thaleslaray-matriz|g' \
    -e 's|matriz-plugin|matriz-plugin|g' \
    "$f"
done
```

**Nota:** os padrões acima são *case-sensitive* e usam delimitadores específicos pra evitar falsos positivos. Não trocar palavra "empresa" isolada.

### 6e. Validar pós-substituição

```bash
# Re-scan pra confirmar que conceito permaneceu
echo "Hits remanescentes (devem ser SÓ conceito):"
grep -rn "empresa" "$MEMORY_DIR" --include="*.md" | head -20

# Se aparecer /matriz: misturado com /matriz: ainda → falha de substituição
if grep -rn "/matriz:" "$MEMORY_DIR" --include="*.md" | grep -v -E "(antiga|legacy|v4|v5)"; then
  echo "⚠️ Ainda há /matriz: em memória. Investigar."
fi
```

## Edge cases

### Arquivo muito antigo

Se data do arquivo > 6 meses, pode ter referências históricas que devem permanecer (ex: "criamos plugin matriz em out/2025"). Manter — é registro histórico válido.

### Memória descreve a própria migração

Se houver entry futura tipo "rename empresa → matriz aplicado em 2026-04-29": **não trocar nada nessa entry específica** (são strings literais sobre o evento histórico).

## Reverter

```bash
git -C ~/.claude diff > /tmp/memory-diff.patch  # se ~/.claude tem git
# ou rollback via backup individual
```

Se não houver git em `~/.claude`, pré-backup é a única defesa:

```bash
# Antes de rodar Fase 6
cp -r "$MEMORY_DIR" "$MEMORY_DIR.backup-$(date +%Y%m%d)"
```
