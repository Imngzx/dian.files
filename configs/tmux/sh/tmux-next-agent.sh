#!/usr/bin/env bash
set -euo pipefail

# Jump to the next finished agent window (marked via @agent_done or window_bell_flag).
# Runs only on keypress (zero background overhead).

client_tty="${1:-}"
cur_sid="${2:-}"
cur_wid="${3:-}"

sep=$'\x1f'

if [[ -z "$cur_sid" || -z "$cur_wid" ]]; then
  IFS="$sep" read -r client_tty cur_sid cur_wid < <(
    tmux display-message -p "#{client_tty}${sep}#{session_id}${sep}#{window_id}"
  )
fi

agent_re='^(agy|omp|claude|grok|codex)$'

same_after_sid=""
same_after_wid=""
same_before_sid=""
same_before_wid=""
other_after_sid=""
other_after_wid=""
other_before_sid=""
other_before_wid=""

seen_cur_window=0
seen_cur_session=0

while IFS="$sep" read -r sid wid bell done_flag cmd wname; do
  if [[ "$sid" == "$cur_sid" ]]; then
    seen_cur_session=1
    if [[ "$wid" == "$cur_wid" ]]; then
      seen_cur_window=1
      continue
    fi
  fi

  [[ "$bell" == "1" || "$done_flag" == "1" ]] || continue
  [[ "$cmd" =~ $agent_re || "$wname" =~ $agent_re ]] || continue

  if [[ "$sid" == "$cur_sid" ]]; then
    if (( seen_cur_window )); then
      if [[ -z "$same_after_wid" ]]; then
        same_after_sid="$sid"
        same_after_wid="$wid"
      fi
    else
      if [[ -z "$same_before_wid" ]]; then
        same_before_sid="$sid"
        same_before_wid="$wid"
      fi
    fi
  else
    if (( seen_cur_session )); then
      if [[ -z "$other_after_wid" ]]; then
        other_after_sid="$sid"
        other_after_wid="$wid"
      fi
    else
      if [[ -z "$other_before_wid" ]]; then
        other_before_sid="$sid"
        other_before_wid="$wid"
      fi
    fi
  fi
done < <(
  tmux list-windows -a -F "#{session_id}${sep}#{window_id}${sep}#{window_bell_flag}${sep}#{@agent_done}${sep}#{pane_current_command}${sep}#{window_name}"
)

target_sid=""
target_wid=""

if [[ -n "$same_after_wid" ]]; then
  target_sid="$same_after_sid"
  target_wid="$same_after_wid"
elif [[ -n "$same_before_wid" ]]; then
  target_sid="$same_before_sid"
  target_wid="$same_before_wid"
elif [[ -n "$other_after_wid" ]]; then
  target_sid="$other_after_sid"
  target_wid="$other_after_wid"
elif [[ -n "$other_before_wid" ]]; then
  target_sid="$other_before_sid"
  target_wid="$other_before_wid"
fi

if [[ -z "$target_wid" ]]; then
  if [[ -n "$client_tty" ]]; then
    tmux display-message -c "$client_tty" "No finished agents"
  else
    tmux display-message "No finished agents"
  fi
  exit 0
fi

if [[ "$target_sid" == "$cur_sid" ]]; then
  tmux set-window-option -qu -t "$target_wid" @agent_done \; select-window -t "$target_wid"
elif [[ -n "$client_tty" ]]; then
  tmux set-window-option -qu -t "$target_wid" @agent_done \; select-window -t "$target_wid" \; switch-client -c "$client_tty" -t "$target_sid"
else
  tmux set-window-option -qu -t "$target_wid" @agent_done \; select-window -t "$target_wid" \; switch-client -t "$target_sid"
fi
