#!/usr/bin/env bash
# Instalador do plugin matriz para Mac/Linux
# Uso: curl -fsSL https://raw.githubusercontent.com/thaleslaray/matriz/master/install.sh | bash

set -e

BOLD='\033[1m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

ok()   { echo -e "${GREEN}✅ $1${NC}"; }
warn() { echo -e "${YELLOW}⚠️  $1${NC}"; }
fail() { echo -e "${RED}❌ $1${NC}"; exit 1; }
info() { echo -e "${BOLD}→ $1${NC}"; }

echo ""
echo -e "${BOLD}Plugin matriz — instalador${NC}"
echo "──────────────────────────────────────────"
echo ""

# 1. Verificar claude CLI
info "Verificando Claude Code..."
if ! command -v claude &>/dev/null; then
  fail "Claude Code não encontrado. Instale em https://claude.ai/code e tente novamente."
fi
ok "Claude Code encontrado: $(claude --version 2>/dev/null | head -1)"

# 2. Adicionar marketplace (idempotente — falha silenciosa se já existe)
info "Adicionando marketplace thaleslaray-matriz..."
if claude plugin marketplace add thaleslaray/matriz 2>/dev/null; then
  ok "Marketplace adicionado"
else
  warn "Marketplace já existia (normal se for reinstalação)"
fi

# 3. Instalar plugin
info "Instalando plugin matriz..."
if claude plugin install matriz@thaleslaray-matriz 2>/dev/null; then
  ok "Plugin instalado"
else
  warn "Plugin já instalado — atualizando..."
  claude plugin update thaleslaray-matriz 2>/dev/null || true
fi

# 4. Criar pastas de workspace
info "Criando estrutura de workspace..."
mkdir -p "$HOME/workspace/companies"
mkdir -p "$HOME/workspace/personal"
ok "~/workspace/companies/ e ~/workspace/personal/ prontas"

# 5. Adicionar source do script matriz ao shell config
PLUGIN_MARKETPLACE="$HOME/.claude/plugins/marketplaces/thaleslaray-matriz/matriz-plugin/scripts/matriz.sh"
SOURCE_LINE="source \"$PLUGIN_MARKETPLACE\""

SHELL_CONFIG=""
SHELL_NAME=$(basename "$SHELL")
case "$SHELL_NAME" in
  zsh)  SHELL_CONFIG="$HOME/.zshrc" ;;
  bash) SHELL_CONFIG="$HOME/.bashrc" ;;
  *)    warn "Shell '$SHELL_NAME' não reconhecido. Adicione manualmente ao seu config:"; echo "  $SOURCE_LINE"; SHELL_CONFIG="" ;;
esac

if [ -n "$SHELL_CONFIG" ]; then
  if grep -q "matriz.sh" "$SHELL_CONFIG" 2>/dev/null; then
    # Remover linha antiga e atualizar
    grep -v "matriz.sh" "$SHELL_CONFIG" > "${SHELL_CONFIG}.tmp"
    mv "${SHELL_CONFIG}.tmp" "$SHELL_CONFIG"
    warn "Removida referência antiga de matriz.sh de $SHELL_CONFIG"
  fi

  {
    echo ""
    echo "# Plugin matriz — navegador de workspace"
    echo "$SOURCE_LINE"
  } >> "$SHELL_CONFIG"

  ok "Comando 'matriz' adicionado a $SHELL_CONFIG"
fi

# 6. Resumo final
echo ""
echo "──────────────────────────────────────────"
echo -e "${GREEN}${BOLD}Instalação concluída!${NC}"
echo ""
echo "Para ativar o comando 'matriz' agora:"
echo ""
if [ -n "$SHELL_CONFIG" ]; then
  echo "  source $SHELL_CONFIG"
fi
echo ""
echo "Depois abra um projeto com:"
echo ""
echo "  matriz            → menu de todos os projetos"
echo "  matriz empresa    → listar empresas de IA"
echo "  matriz pessoal    → listar projetos pessoais"
echo ""
echo "Na sessão do Claude, use /matriz:criar-empresa para começar."
echo ""
