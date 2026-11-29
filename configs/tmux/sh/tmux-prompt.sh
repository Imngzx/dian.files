#!/usr/bin/env bash
set -euo pipefail

kind=${1:-}
case $kind in
  new-session|rename-session|rename-window) ;;
  *)
    printf 'tmux-prompt: unknown prompt type\n' >&2
    exit 2
    ;;
esac

IFS=$'\x1f' read -r session_id window_id client_tty pane_cwd session_name window_name primary_hex < <(
  tmux display-message -p $'#{session_id}\x1f#{window_id}\x1f#{client_tty}\x1f#{pane_current_path}\x1f#{session_name}\x1f#{window_name}\x1f#{@noctalia_primary}'
)

case $kind in
  new-session)
    initial=''
    ;;
  rename-session)
    initial="$session_name"
    ;;
  rename-window)
    initial="$window_name"
    ;;
esac

if [[ $primary_hex =~ ^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})$ ]]; then
  printf -v prompt_str '\001\033[38;2;%d;%d;%dm\002  \001\033[0m\002' \
    "0x${BASH_REMATCH[1]}" "0x${BASH_REMATCH[2]}" "0x${BASH_REMATCH[3]}"
else
  prompt_str='  '
fi

set -o emacs
trap 'printf "\033[>4;0m"' EXIT
trap 'exit 0' INT
printf '\033[>4;1m'
bind 'set keyseq-timeout 50' 2>/dev/null || true
bind -x '"\e": kill -INT $$' 2>/dev/null || true
bind '"\C-h": backward-kill-word' 2>/dev/null || true
bind '"\e[127;5u": backward-kill-word' 2>/dev/null || true
bind '"\e[27;5;127~": backward-kill-word' 2>/dev/null || true
bind '"\e[8;5u": backward-kill-word' 2>/dev/null || true
bind '"\e[27;5;8~": backward-kill-word' 2>/dev/null || true

value=''
if ! read -e -r -p "$prompt_str" -i "$initial" value; then
  exit 0
fi
[[ -n $value ]] || exit 0

case $kind in
  new-session)
    if ! tmux has-session -t "=$value" 2>/dev/null; then
      tmux new-session -d -s "$value" -c "$pane_cwd"
    fi
    tmux switch-client -c "$client_tty" -t "=$value"
    ;;
  rename-session)
    tmux rename-session -t "$session_id" "$value"
    ;;
  rename-window)
    tmux rename-window -t "$window_id" "$value"
    ;;
esac
