#!/bin/bash
# Briefing executivo — roda via plugin em toda sessao
# Se nao tem empresa no diretorio, sai silencioso
CD="${CLAUDE_PROJECT_DIR:-.}"

[ ! -f "$CD/.claude/employees.json" ] && exit 0

COMPANY=$(awk '/^name:/{print $2, $3, $4, $5}' "$CD/.claude/company.md" 2>/dev/null | head -1)
[ -z "$COMPANY" ] && exit 0

TOTAL=$(jq '.employees | length' "$CD/.claude/employees.json" 2>/dev/null || echo 0)
HIRED=$(jq '[.employees[] | select(.status=="hired")] | length' "$CD/.claude/employees.json" 2>/dev/null || echo 0)
ONBOARDING=$(jq '[.employees[] | select(.status=="onboarding")] | length' "$CD/.claude/employees.json" 2>/dev/null || echo 0)
NAMES=$(jq -r '.employees[] | .name + " (" + .role + ")"' "$CD/.claude/employees.json" 2>/dev/null | paste -sd " | " -)

# Onboarding pendentes
ONBOARDING_NAMES=$(jq -r '.employees[] | select(.status=="onboarding") | "  - " + .name + " (" + .role + ")"' "$CD/.claude/employees.json" 2>/dev/null)

# Alertas
CRITICOS=$(grep -c "severidade: critico" "$CD/.claude/ops/alerts.yaml" 2>/dev/null | tail -1 || echo 0)
ALTOS=$(grep -c "severidade: alto" "$CD/.claude/ops/alerts.yaml" 2>/dev/null | tail -1 || echo 0)
CRITICOS=${CRITICOS:-0}
ALTOS=${ALTOS:-0}

# Extrair titulos dos alertas criticos
ALERTAS_CRITICOS=""
if [ "$CRITICOS" -gt 0 ] 2>/dev/null; then
  ALERTAS_CRITICOS=$(awk '/severidade: critico/{found=1} found && /titulo:/{print "  - " $2 " " $3 " " $4 " " $5 " " $6 " " $7; found=0}' "$CD/.claude/ops/alerts.yaml" 2>/dev/null)
fi

if [ "$CRITICOS" -gt 0 ] 2>/dev/null; then SAUDE="CRITICO"
elif [ "$ALTOS" -gt 0 ] 2>/dev/null; then SAUDE="ATENCAO"
else SAUDE="SAUDAVEL"; fi

RECENT=$(git -C "$CD" log --format="%s (%ar)" -3 2>/dev/null | sed 's/^feat: //;s/^fix: //;s/^refactor: //;s/^feat([^)]*): //;s/^fix([^)]*): //' || echo "sem atividade recente")

echo "BRIEFING EXECUTIVO - Apresente este resumo COMPLETO ao fundador antes de qualquer outra coisa. Use emojis para status (ativa=checkmark verde, onboarding=circulo amarelo, critico=circulo vermelho). No final, use AskUserQuestion com as acoes recomendadas como opcoes selecionar (formato interativo com setas, NAO texto livre)."
echo ""
echo "$COMPANY - $(date +%d/%b/%Y)"
echo "Saude: $SAUDE ($CRITICOS criticos, $ALTOS altos)"
echo ""
echo "Time ($TOTAL): $HIRED ativos, $ONBOARDING em integracao"
echo "  $NAMES"

if [ -n "$ONBOARDING_NAMES" ]; then
  echo ""
  echo "Pendente de onboarding:"
  echo "$ONBOARDING_NAMES"
fi

if [ "$CRITICOS" -gt 0 ] 2>/dev/null; then
  echo ""
  echo "ALERTAS CRITICOS (acao necessaria):"
  echo "$ALERTAS_CRITICOS"
fi

if [ "$ALTOS" -gt 0 ] 2>/dev/null; then
  ALERTAS_ALTOS=$(awk '/severidade: alto/{found=1} found && /titulo:/{print "  - " $2 " " $3 " " $4 " " $5 " " $6 " " $7; found=0}' "$CD/.claude/ops/alerts.yaml" 2>/dev/null)
  echo ""
  echo "ALERTAS ALTOS:"
  echo "$ALERTAS_ALTOS"
fi

echo ""
echo "Atividade recente:"
echo "$RECENT" | sed 's/^/  - /'
# Montar lista de acoes pendentes (ordem de prioridade)
ACOES=""
NUM=1

# 1. Onboarding primeiro — funcionario parado esperando
if [ -n "$ONBOARDING_NAMES" ]; then
  ACOES="${ACOES}  ${NUM}. Completar onboarding dos funcionarios pendentes\n"
  NUM=$((NUM+1))
fi

# 2. Alertas criticos depois — podem depender do onboarding
if [ "$CRITICOS" -gt 0 ] 2>/dev/null; then
  ACOES="${ACOES}  ${NUM}. Resolver alertas criticos\n"
  NUM=$((NUM+1))
fi

# 3. Contratar se time pequeno
if [ "$TOTAL" -le 1 ] 2>/dev/null; then
  ACOES="${ACOES}  ${NUM}. Contratar primeiro especialista (/matriz:contratar)\n"
  NUM=$((NUM+1))
fi

# 4. Diagnostico sempre disponivel
ACOES="${ACOES}  ${NUM}. Diagnostico estrategico (/matriz:diagnostico)\n"
NUM=$((NUM+1))
ACOES="${ACOES}  ${NUM}. Outra coisa\n"

echo ""
echo "ACOES RECOMENDADAS (apresente via AskUserQuestion com opcoes numeradas):"
printf "$ACOES"
