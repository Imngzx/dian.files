#!/usr/bin/env bash
current_id="${1:-}"
server_socket="${TMUX%%,*}"

if [[ -n "$server_socket" ]] && [[ ! -S "$server_socket" ]]; then
  server_socket="$(tmux display-message -p '#{socket_path}' 2>/dev/null)"
fi
if [[ -n "$server_socket" ]] && [[ -S "$server_socket" ]]; then
  tmux_cmd=(tmux -S "$server_socket")
else
  tmux_cmd=(tmux)
fi

if [[ -z "$current_id" ]] && [[ -n "${TMUX:-}" ]]; then
  # $TMUX format is "<socket_path>,<server_pid>,<session_id_num>".
  session_num="${TMUX##*,}"
  if [[ "$session_num" != "$TMUX" ]] && [[ -n "$session_num" ]]; then
    current_id="\$$session_num"
  fi
fi
if [[ -z "$current_id" ]] && [[ -n "${TMUX_PANE:-}" ]]; then
  current_id="$("${tmux_cmd[@]}" display-message -p -t "$TMUX_PANE" '#{session_id}' 2>/dev/null)" || true
fi
if [[ -z "$current_id" ]]; then
  current_id="$("${tmux_cmd[@]}" display-message -p '#{session_id}' 2>/dev/null)" || exit 0
fi
[[ -n "$current_id" ]] || exit 0

total=0
position=0
while IFS= read -r sid; do
  [[ -n "$sid" ]] || continue
  total=$((total + 1))
  if [[ "$sid" = "$current_id" ]]; then
    position=$total
  fi
done < <("${tmux_cmd[@]}" list-sessions -F '#{session_id}' 2>/dev/null)

if [[ "$total" -gt 0 ]]; then
  [[ "$position" -gt 0 ]] || position=1
  printf '[%d/%d]' "$position" "$total"
fi
