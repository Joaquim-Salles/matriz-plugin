#!/bin/bash
# Bloqueia Stage 5 writes (criação de funcionário) em /matriz:contratar
# quando candidato não foi aprovado via AskUserQuestion pelo fundador.
#
# Barreira mecânica análoga ao block-direct-research.sh — previne regressão
# em auto mode onde modelo racionalizaria "pular AskUserQuestion pra economizar
# tempo" e criar funcionário sem aprovação real do fundador.
#
# Como funciona:
# - Skill /matriz:contratar cria ~/.claude/.contratar-stages-active antes do
#   Stage 3 (já existente, pro hook de pesquisa).
# - DEPOIS do AskUserQuestion "Apresentar candidato" retornar "Aprovar", a skill
#   cria ~/.claude/.contratar-candidate-approved.
# - Stage 5 remove AMBOS markers no final.
# - Este hook intercepta Write/Edit em .claude/skills/ e .claude/agents/:
#     - Se marker .contratar-stages-active EXISTE (estamos em /contratar ativo)
#     - E marker .contratar-candidate-approved NÃO EXISTE
#     - → bloqueia (modelo tentou pular AskUserQuestion).
#
# Bypass: CLAUDE_HOOK_BYPASS_HITL=1 antes do tool call (uso legítimo raro:
# import manual, correção pós-facto de arquivo corrompido).
#
# Origem: v4.0.3 patch preventivo. Aprendizado CLARA v2 (2026-04-22) mostrou
# que texto "INVIOLÁVEL" em SKILL.md não segura modelo em auto mode — só barreira
# mecânica via hook.

INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty' 2>/dev/null)

# Só age sobre Write e Edit
case "$TOOL_NAME" in
  Write|Edit) ;;
  *) exit 0 ;;
esac

# Bypass explícito
if [ "${CLAUDE_HOOK_BYPASS_HITL:-0}" = "1" ]; then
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

# Stage 5 write detectado. Exigir aprovação do candidato
MARKER_APPROVED="$HOME/.claude/.contratar-candidate-approved"
if [ -f "$MARKER_APPROVED" ]; then
  exit 0  # candidato aprovado pelo fundador via AskUserQuestion → libera
fi

# BLOQUEAR
cat >&2 <<'EOF'
🚫 [empresa hook] Criação de funcionário bloqueada — candidato não foi aprovado.

Marker ~/.claude/.contratar-candidate-approved NÃO existe.

Este marker deve ser criado SÓ APÓS o AskUserQuestion "Apresentar candidato"
retornar "Aprovar" pelo fundador real no terminal. Se você está em auto mode
e racionalizando "pulo o AskUserQuestion pra economizar tempo", PARE.

Isso foi regressão documentada (incidente CLARA v2 em 2026-04-22):
modelo em auto mode pulou HITL e criou agente que o fundador nunca validou.

Forma correta:
  1. Invoque AskUserQuestion "Apresentar candidato" de verdade
  2. Aguarde resposta real do fundador no terminal
  3. Se resposta = "Aprovar" → execute: touch ~/.claude/.contratar-candidate-approved
  4. Prossiga com Stage 5

Bypass legítimo (raro — ex: --import manual, correção pós-facto):
  CLAUDE_HOOK_BYPASS_HITL=1

Se marker stages-active está obsoleto (skill abortou e não limpou):
  rm ~/.claude/.contratar-stages-active ~/.claude/.contratar-candidate-approved
EOF
exit 2
