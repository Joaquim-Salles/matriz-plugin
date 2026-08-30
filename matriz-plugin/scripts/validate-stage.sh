#!/bin/bash
# validate-stage.sh — Quality gate para stages do hiring pipeline
# Uso: validate-stage.sh <stage> <research-dir>
# Exit 0 = OK, Exit 2 = bloqueado (arquivo faltando ou incompleto)

STAGE="$1"
RESEARCH_DIR="$2"

if [ -z "$STAGE" ] || [ -z "$RESEARCH_DIR" ]; then
  echo "Uso: validate-stage.sh <stage> <research-dir>" >&2
  exit 0  # graceful — nao bloquear se chamado sem args
fi

# Se o dir de research nao existe, nao ha o que validar
if [ ! -d "$RESEARCH_DIR" ]; then
  exit 0
fi

check_file_min_lines() {
  local file="$1"
  local min_lines="$2"
  local label="$3"

  if [ ! -f "$file" ]; then
    echo "BLOQUEADO: $label nao encontrado em $file" >&2
    exit 2
  fi

  local lines
  lines=$(wc -l < "$file" | tr -d ' ')
  if [ "$lines" -lt "$min_lines" ]; then
    echo "BLOQUEADO: $label tem apenas $lines linhas (minimo: $min_lines)" >&2
    exit 2
  fi
}

case "$STAGE" in
  1|skills)
    check_file_min_lines "$RESEARCH_DIR/etapa-1-skills.md" 10 "etapa-1-skills.md"
    # Verificar que tem pelo menos 6 skills (linhas com |)
    skill_count=$(grep -c '|' "$RESEARCH_DIR/etapa-1-skills.md" 2>/dev/null || echo 0)
    if [ "$skill_count" -lt 6 ]; then
      echo "BLOQUEADO: etapa-1-skills.md tem apenas $skill_count linhas com tabela (minimo: 6 skills)" >&2
      exit 2
    fi
    ;;
  2|deepdive)
    check_file_min_lines "$RESEARCH_DIR/etapa-2-deepdive.md" 30 "etapa-2-deepdive.md"
    ;;
  3|nicho)
    check_file_min_lines "$RESEARCH_DIR/etapa-3-nicho.md" 10 "etapa-3-nicho.md"
    ;;
  4|candidatos)
    check_file_min_lines "$RESEARCH_DIR/scorecard.md" 5 "scorecard.md"
    check_file_min_lines "$RESEARCH_DIR/candidatos.md" 15 "candidatos.md"
    ;;
  5|criacao)
    # Extrair id do cargo da pasta de research
    cargo_id=$(basename "$RESEARCH_DIR")
    project_root=$(dirname "$(dirname "$RESEARCH_DIR")")

    check_file_min_lines "$project_root/skills/$cargo_id/SKILL.md" 100 "skills/$cargo_id/SKILL.md"

    if [ ! -f "$project_root/agents/$cargo_id.md" ]; then
      echo "BLOQUEADO: agents/$cargo_id.md nao encontrado" >&2
      exit 2
    fi

    if [ ! -f "$project_root/employees.json" ]; then
      echo "BLOQUEADO: employees.json nao encontrado" >&2
      exit 2
    fi

    # Verificar que o id esta no employees.json
    if ! grep -q "\"$cargo_id\"" "$project_root/employees.json" 2>/dev/null; then
      echo "BLOQUEADO: $cargo_id nao encontrado em employees.json" >&2
      exit 2
    fi
    ;;
  *)
    echo "Stage desconhecido: $STAGE (validos: 1-5, skills, deepdive, nicho, candidatos, criacao)" >&2
    exit 0  # graceful
    ;;
esac

echo "OK: stage $STAGE validado"
exit 0
