#!/bin/bash
# Roda no SessionStart. Detecta estado do ambiente em 3 casos:
# 1. Itens tecnicos faltando → instrui user a rodar install.sh novamente
# 2. Ambiente ok + workspace vazio → "primeiro uso", instrui Claude a perguntar o que criar
# 3. Ambiente ok + workspace com projetos → exit 0 silencioso

MISSING=()

# Pastas de workspace
[ ! -d "$HOME/workspace/companies" ] && MISSING+=("pasta ~/workspace/companies/")
[ ! -d "$HOME/workspace/personal"  ] && MISSING+=("pasta ~/workspace/personal/")

# Comando matriz configurado no shell config (grep é mais confiável que `type`
# porque hooks rodam em bash mesmo quando o usuário usa zsh — `type` falha nesses casos)
SHELL_CONFIGS=("$HOME/.zshrc" "$HOME/.bashrc" "$HOME/.bash_profile" "$HOME/.profile")
MATRIZ_CONFIGURED=false
for cfg in "${SHELL_CONFIGS[@]}"; do
  if grep -qE "matriz\.sh|^matriz\s*\(\)" "$cfg" 2>/dev/null; then
    MATRIZ_CONFIGURED=true
    break
  fi
done
# Fallback: também aceita se o binário existir (ex: instalação manual via PATH)
command -v matriz &>/dev/null && MATRIZ_CONFIGURED=true
$MATRIZ_CONFIGURED || MISSING+=("comando 'matriz' no shell")

if [ ${#MISSING[@]} -gt 0 ]; then
  echo "SETUP NECESSARIO - O ambiente do plugin matriz nao esta configurado corretamente."
  echo "Itens faltando:"
  for item in "${MISSING[@]}"; do
    echo "  - $item"
  done
  echo ""
  echo "INSTRUCAO: Informe ao usuario que precisa rodar o instalador novamente:"
  echo "  Mac/Linux: curl -fsSL https://raw.githubusercontent.com/thaleslaray/matriz/master/install.sh | bash"
  echo "  Windows:   irm  https://raw.githubusercontent.com/thaleslaray/matriz/master/install.ps1  | iex"
  echo "Nao prossiga com outras acoes antes do ambiente estar completo."
  exit 0
fi

# Primeiro uso: ambiente ok mas workspace vazio
COMPANIES_COUNT=$(find "$HOME/workspace/companies" -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')
PERSONAL_COUNT=$(find "$HOME/workspace/personal"  -mindepth 1 -maxdepth 1 -type d 2>/dev/null | wc -l | tr -d ' ')

if [ "$COMPANIES_COUNT" -eq 0 ] && [ "$PERSONAL_COUNT" -eq 0 ]; then
  echo "PRIMEIRO USO - Workspace vazio. Ambiente configurado corretamente."
  echo ""
  echo "INSTRUCAO: Pergunte ao usuario o que quer criar usando AskUserQuestion."
  echo "Opcoes:"
  echo "  1. Empresa de IA — time de agentes para um negocio (/matriz:criar-empresa)"
  echo "  2. Espaco pessoal — assistentes para vida: saude, financas, casa (/matriz:criar-eupresa)"
  echo ""
  echo "Depois invoque a skill correspondente. Nao faca mais nada antes dessa escolha."
fi
