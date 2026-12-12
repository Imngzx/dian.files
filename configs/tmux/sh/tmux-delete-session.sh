#!/usr/bin/env bash
set -u

session_id=${1:-}
pane_id=${2:-}
server_socket=${3:-}

if [[ -z "$server_socket" ]]; then
  server_socket="${TMUX%%,*}"
  if [[ -n "$server_socket" ]] && [[ ! -S "$server_socket" ]]; then
    server_socket=''
  fi
fi
if [[ -n "$server_socket" ]]; then
  tmux_cmd=(tmux -S "$server_socket")
else
  tmux_cmd=(tmux)
fi

if [[ -z "$session_id" ]]; then
  session_id=$("${tmux_cmd[@]}" display-message -p '#{session_id}' 2>/dev/null) || exit 1
fi
if [[ -z "$pane_id" ]]; then
  pane_id=${TMUX_PANE:-}
fi

# Switch to the most recently active session other than the one being removed.
target_session=$(
  "${tmux_cmd[@]}" list-sessions -F '#{session_activity} #{session_id}' 2>/dev/null |
    sort -rn |
    awk -v current="$session_id" '$2 != current { print $2; exit }'
)

if [[ -n "$target_session" ]]; then
  client_name=''
  if [[ -n "$pane_id" ]]; then
    client_name=$("${tmux_cmd[@]}" display-message -p -t "$pane_id" '#{client_name}' 2>/dev/null) || true
  fi

  if [[ -n "$client_name" ]]; then
    if ! "${tmux_cmd[@]}" switch-client -c "$client_name" -t "$target_session"; then
      "${tmux_cmd[@]}" display-message "Could not switch session before deleting #$session_id"
    fi
  else
    "${tmux_cmd[@]}" switch-client -t "$target_session" || true
  fi
fi

"${tmux_cmd[@]}" kill-session -t "$session_id"
