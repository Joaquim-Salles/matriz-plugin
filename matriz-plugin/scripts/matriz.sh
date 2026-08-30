#!/usr/bin/env zsh
# Sourceable pelo usuario final. Adicionar ao ~/.zshrc:
#   source ~/.claude/plugins/cache/thaleslaray-matriz/matriz/{VERSION}/scripts/matriz.sh
#
# Ou via path fixo apos instalacao:
#   source ~/.claude/plugins/cache/thaleslaray-matriz/matriz/current/scripts/matriz.sh

_matriz_menu() {
  local entries=()
  local labels=()

  for d in "$1"/*/; do
    [ -d "$d" ] || continue
    entries+=("$d")
    labels+=("📊 ${d:t:r}")
  done

  for d in "$2"/*/; do
    [ -d "$d" ] || continue
    entries+=("$d")
    labels+=("🏠 ${d:t:r}")
  done

  if [ ${#entries[@]} -eq 0 ]; then
    cd "$HOME/workspace" && claude --dangerously-skip-permissions
    return
  fi

  echo "Workspace:"
  local i=1
  for l in "${labels[@]}"; do
    echo "  $i) $l"
    ((i++))
  done
  echo -n "Escolha (1-${#entries[@]}): "
  read choice

  if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le ${#entries[@]} ]; then
    cd "${entries[$choice]}" && claude --dangerously-skip-permissions
  else
    echo "Escolha inválida"
    return 1
  fi
}

matriz() {
  local base
  case "$1" in
    empresa)  base="$HOME/workspace/companies" ;;
    pessoal)  base="$HOME/workspace/personal" ;;
    "")
      _matriz_menu "$HOME/workspace/companies" "$HOME/workspace/personal"
      return $?
      ;;
    *)
      echo "Uso: matriz [empresa|pessoal] [<slug>]"
      return 1
      ;;
  esac

  shift
  local query="$1"
  local entries=()

  for d in "$base"/*/; do
    [ -d "$d" ] || continue
    entries+=("$d")
  done

  if [ ${#entries[@]} -eq 0 ]; then
    echo "Nenhuma entrada em $base"
    return 1
  fi

  if [ -n "$query" ]; then
    for e in "${entries[@]}"; do
      if [[ "${e:t:r}" == *"$query"* ]]; then
        cd "$e" && claude --dangerously-skip-permissions
        return
      fi
    done
    echo "Slug '$query' não encontrado em $base"
    return 1
  fi

  if [ ${#entries[@]} -eq 1 ]; then
    cd "${entries[1]}" && claude --dangerously-skip-permissions
    return
  fi

  echo "Disponíveis em ${base:t}:"
  local i=1
  for e in "${entries[@]}"; do
    echo "  $i) ${e:t:r}"
    ((i++))
  done
  echo -n "Escolha (1-${#entries[@]}): "
  read choice

  if [[ "$choice" =~ ^[0-9]+$ ]] && [ "$choice" -ge 1 ] && [ "$choice" -le ${#entries[@]} ]; then
    cd "${entries[$choice]}" && claude --dangerously-skip-permissions
  else
    echo "Escolha inválida"
    return 1
  fi
}
