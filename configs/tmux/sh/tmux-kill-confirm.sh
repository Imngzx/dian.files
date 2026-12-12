#!/usr/bin/env bash
set -u

session_id='' pane_id='' session_name='' server_socket='' primary_hex=''
if ! IFS=$'\x1f' read -r session_id pane_id session_name server_socket primary_hex < <(
  tmux display-message -p $'#{session_id}\x1f#{pane_id}\x1f#{session_name}\x1f#{socket_path}\x1f#{@noctalia_primary}' 2>/dev/null
) || [[ -z "$session_id" ]]; then
  printf 'tmux-kill-confirm: could not determine the current session\n' >&2
  exit 2
fi
[[ -n "$session_name" ]] || session_name=unknown

if [[ $primary_hex =~ ^#([0-9a-fA-F]{2})([0-9a-fA-F]{2})([0-9a-fA-F]{2})$ ]]; then
  printf '\033[38;2;%d;%d;%dm  \033[0mKill session %s? (y/n) ' \
    "0x${BASH_REMATCH[1]}" "0x${BASH_REMATCH[2]}" "0x${BASH_REMATCH[3]}" "$session_name"
else
  printf '  Kill session %s? (y/n) ' "$session_name"
fi
IFS= read -r -n 1 answer || true
printf '\n'

case $answer in
  y|Y)
    exec ~/.config/tmux/sh/tmux-delete-session.sh "$session_id" "$pane_id" "$server_socket"
    ;;
  *)
    exit 0
    ;;
esac
