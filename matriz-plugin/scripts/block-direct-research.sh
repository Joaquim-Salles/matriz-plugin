#!/bin/bash
# Bloqueia perplexity_research direto durante Stages 2/3/4 de /matriz:contratar.
#
# Como funciona:
# - A skill /matriz:contratar (fluxo-especialista) cria o marker
#   ~/.claude/.contratar-stages-active antes de entrar em Stage 2
#   e remove antes de Stage 5.
# - Este hook PreToolUse checa o marker:
#   - Se EXISTE → bloqueia perplexity_research direto, força uso de
#     Skill(skill="pesquisa", args="-f ...") como motor.
#   - Se NÃO EXISTE → permite (uso ad-hoc fora de fluxo).
#
# Bypass: CLAUDE_HOOK_BYPASS_RESEARCH_BLOCK=1 antes do tool call.
#
# Origem: incidente CLARA v2 (2026-04-22) — assistant chamou
# perplexity_research direto pulando o motor /pesquisa, comprometendo
# Phase Gate, CRAAP scoring e HITL de sub-tópicos. Ver docs/feedback.md.

INPUT=$(cat)
TOOL_NAME=$(echo "$INPUT" | jq -r '.tool_name // empty' 2>/dev/null)

# Só age sobre tools wrapped
if [ "$TOOL_NAME" != "mcp__perplexity__perplexity_research" ]; then
  exit 0
fi

# Bypass explícito
if [ "${CLAUDE_HOOK_BYPASS_RESEARCH_BLOCK:-0}" = "1" ]; then
  exit 0
fi

# Só bloqueia se marker do /contratar existir
MARKER="$HOME/.claude/.contratar-stages-active"
if [ ! -f "$MARKER" ]; then
  exit 0  # Fora de /contratar = liberar
fi

# BLOQUEAR
cat >&2 <<'EOF'
🚫 [empresa hook] perplexity_research direto bloqueado.

Marker ~/.claude/.contratar-stages-active está ativo — você está dentro
de Stages 2, 3 ou 4 do /matriz:contratar.

Por design da skill (CLAUDE.md §6.5 Lei 3), pesquisa externa nesses
stages DEVE passar pelo motor /pesquisa -f, que garante:

  - Funil 3 níveis (varredura → análise → deep dive)
  - Phase Gate: ≥2 fontes independentes por fato-chave
  - CRAAP scoring de cada fonte
  - HITL de sub-tópicos antes do Nível 3
  - Relatório salvo em ~/pesquisas/

Forma correta:
  Skill(skill="pesquisa", args="-f <tema bilingue EN+PT-BR>")

Bypass legítimo (raro — uso ad-hoc fora de fluxo):
  CLAUDE_HOOK_BYPASS_RESEARCH_BLOCK=1

Se o marker está obsoleto (skill terminou mas não removeu):
  rm ~/.claude/.contratar-stages-active
EOF
exit 2
