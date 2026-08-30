#!/bin/bash
# Bloqueia Stage 5 writes (criação de arquivos do especialista) em
# /matriz:contratar quando os stages de pesquisa (SCORE-1, 3, 4) não
# foram executados.
#
# Análogo ao block-skip-hitl.sh — barreira mecânica contra regressão onde
# modelo em auto mode racionaliza "brand/ já rico, não preciso pesquisar"
# e pula stages, gerando skill sem validação externa.
#
# Como funciona:
# - Skill /matriz:contratar cria ~/.claude/.contratar-stages-active antes de
#   iniciar Stage SCORE-1 (já existente, pro hook de pesquisa direta).
# - Cada stage de pesquisa, ao completar, cria seu marker:
#     - ~/.claude/.contratar-stage-score-1-done  (após Stage SCORE-1 Discovery)
#     - ~/.claude/.contratar-stage-3-done         (após Stage 3 gaps-research)
#     - ~/.claude/.contratar-stage-4-done         (após Stage 4 validação+constraints)
# - Stage 5 é bloqueado (Write em .claude/skills/ ou .claude/agents/) se:
#     - marker .contratar-stages-active EXISTE (estamos em /contratar ativo)
#     - E QUALQUER um dos 3 markers de stages NÃO existe
#     → significa que o modelo pulou pelo menos um stage de pesquisa.
# - Cleanup final do Stage 5 remove TODOS os markers.
#
# Bypass: CLAUDE_HOOK_BYPASS_STAGES=1 (uso legítimo raro: --import manual,
# correção pós-facto de arquivo corrompido, retomada de fluxo interrompido).
#
# Origem: v4.1.1 patch. Entries documentadas no incidente:
# - 2026-04-22 "auto mode burlou motor /pesquisa em re-contratação CLARA"
# - 2026-04-23 "/contratar atalhou stages na CLARA v3" (padrão recorrente)
# Texto no SKILL.md sozinho não segura — precisa barreira mecânica.

INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty' 2>/dev/null)

# Só age sobre Write e Edit
case "$TOOL_NAME" in
  Write|Edit) ;;
  *) exit 0 ;;
esac

# Bypass explícito
if [ "${CLAUDE_HOOK_BYPASS_STAGES:-0}" = "1" ]; then
  exit 0
fi

# Fora de /contratar = liberar
MARKER_ACTIVE="$HOME/.claude/.contratar-stages-active"
if [ ! -f "$MARKER_ACTIVE" ]; then
  exit 0
fi

# Dentro de /contratar. Extrair path do tool input
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // empty' 2>/dev/null)
if [ -z "$FILE_PATH" ]; then
  exit 0  # sem path — não é write de arquivo
fi

# Só age sobre writes em .claude/skills/ ou .claude/agents/ (arquivos Stage 5)
case "$FILE_PATH" in
  *.claude/skills/*|*.claude/agents/*) ;;
  *) exit 0 ;;
esac

# Stage 5 write detectado. Verificar markers dos 3 stages de pesquisa
MARKER_SCORE_1="$HOME/.claude/.contratar-stage-score-1-done"
MARKER_STAGE_3="$HOME/.claude/.contratar-stage-3-done"
MARKER_STAGE_4="$HOME/.claude/.contratar-stage-4-done"

MISSING=()
[ ! -f "$MARKER_SCORE_1" ] && MISSING+=("Stage SCORE-1 (descoberta paralela de skills existentes)")
[ ! -f "$MARKER_STAGE_3" ]  && MISSING+=("Stage 3 (pesquisa externa nos gaps via /pesquisa -f)")
[ ! -f "$MARKER_STAGE_4" ]  && MISSING+=("Stage 4 (validação de frameworks + constraints de plataforma)")

if [ ${#MISSING[@]} -eq 0 ]; then
  exit 0  # Todos stages executados — libera
fi

# BLOQUEAR
cat >&2 <<EOF
🚫 [empresa hook] Stage 5 bloqueado — stages de pesquisa NÃO foram executados.

Stages que faltam executar:
$(printf '  - %s\n' "${MISSING[@]}")

Você NÃO pode atalhar stages de pesquisa no /matriz:contratar, mesmo que:
  - brand/ já esteja rico
  - o cargo seja canonical (ex: controller, copywriter)
  - auto mode esteja ativo
  - queira economizar tokens ou tempo

Por quê: skill sem validação externa é dado falso. Aprendizado documentado:
  - 2026-04-22 (CLARA v2): auto mode pulou /pesquisa, Phase Gate ≥2 fontes virou teatro
  - 2026-04-23 (CLARA v3): atalho recorrente com mesmo racional "brand rico"

Forma correta:
  1. Voltar pro Stage que faltou
  2. Executar completo (pesquisa retorna vazio pra cargo canônico? tudo bem,
     mas RODOU, é auditável, gera artefato em .claude/research/{cargo}/)
  3. Criar o marker correspondente:
       touch ~/.claude/.contratar-stage-score-1-done
       touch ~/.claude/.contratar-stage-3-done
       touch ~/.claude/.contratar-stage-4-done
  4. Prosseguir pro Stage 5

Bypass legítimo (raro — --import manual, correção pós-facto, retomada):
  CLAUDE_HOOK_BYPASS_STAGES=1

Se markers stages-active está obsoleto (skill abortou e não limpou):
  rm ~/.claude/.contratar-stages-active ~/.claude/.contratar-stage-*-done ~/.claude/.contratar-candidate-approved
EOF
exit 2
