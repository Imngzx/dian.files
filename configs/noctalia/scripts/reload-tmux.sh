#!/usr/bin/env bash
set -euo pipefail

command -v tmux >/dev/null 2>&1 || exit 0

if [ -f "$HOME/.tmux.conf" ]; then
  config_file="$HOME/.tmux.conf"
elif [ -n "${XDG_CONFIG_HOME:-}" ] && [ -f "$XDG_CONFIG_HOME/tmux/tmux.conf" ]; then
  config_file="$XDG_CONFIG_HOME/tmux/tmux.conf"
elif [ -f "$HOME/.config/tmux/tmux.conf" ]; then
  config_file="$HOME/.config/tmux/tmux.conf"
else
  exit 0
fi

real_config="$(readlink -f "$config_file" 2>/dev/null || printf '%s' "$config_file")"
socket_dir="${TMUX_TMPDIR:-/tmp}/tmux-$(id -u)"
[ -d "$socket_dir" ] || exit 0

for socket_path in "$socket_dir"/*; do
  [ -S "$socket_path" ] || continue

  config_files="$(
    tmux -N -S "$socket_path" display-message -p '#{config_files}' 2>/dev/null
  )" || continue

  case ",$config_files," in
    *",$config_file,"*|*",$real_config,"*)
      tmux -N -S "$socket_path" source-file "$config_file" 2>/dev/null || true
      ;;
  esac
done
