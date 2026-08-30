#!/bin/bash
# Verifica se o plugin matriz esta na versao mais recente
# Roda no SessionStart — avisa se tiver update disponivel

CURRENT=$(claude plugins list 2>/dev/null | grep -A1 "matriz@thaleslaray-matriz" | grep "Version:" | awk '{print $2}')

if [ -z "$CURRENT" ]; then
  exit 0  # plugin nao encontrado, nao bloquear
fi

# Checar se tem update disponivel
UPDATE_CHECK=$(claude plugins update matriz@thaleslaray-matriz --dry-run 2>&1 || true)

if echo "$UPDATE_CHECK" | grep -qi "new version\|update available\|can be updated"; then
  echo "⚠️ Plugin matriz tem atualizacao disponivel (atual: $CURRENT)"
  echo "   Rode: claude plugins update matriz@thaleslaray-matriz"
fi

exit 0
