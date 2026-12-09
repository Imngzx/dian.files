#!/usr/bin/env bash
# Mark the current tmux window as @agent_working=1 when an agent starts working,
# and run a lightweight on-demand spinner loop that exits automatically when idle.
# Compatible with agy PreInvocation hooks (always prints {} on stdout) and other CLIs.

spinner_lockdir() {
  local sock_path="${TMUX%%,*}"
  local sock_key="${sock_path//[^a-zA-Z0-9]/_}"
  printf '%s/tmux-agent-spinner-%s-%s.lock' "${TMPDIR:-/tmp}" "${UID:-$(id -u)}" "$sock_key"
}

spinner_is_running() {
  local lockdir="$1"
  local old_pid=""
  [[ -r "$lockdir/pid" ]] && read -r old_pid < "$lockdir/pid" 2>/dev/null || true
  [[ -n "$old_pid" ]] && kill -0 "$old_pid" 2>/dev/null
}

pane_is_working() {
  local wid="$1"
  local title="$2"
  if [[ "$title" == *[⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏⣾⣽⣻⢿⡿⣟⣯⣷]* ]]; then
    return 0
  fi
  tmux capture-pane -p -t "$wid" 2>/dev/null | awk '
    BEGIN {
      n_spin = split("⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏ ⣾ ⣽ ⣻ ⢿ ⡿ ⣟ ⣯ ⣷", spin, " ")
    }
    NF { a[n++] = $0 }
    END {
      start = (n > 6 ? n - 6 : 0)
      for (i = start; i < n; i++) {
        line = a[i]
        for (j = 1; j <= n_spin; j++) {
          if (index(line, spin[j]) > 0) exit 0
        }
        low = tolower(line)
        if (index(low, "esc to cancel") > 0 ||
            index(low, "esc to interrupt") > 0 ||
            index(low, "esc to stop") > 0 ||
            index(low, "ctrl+c to cancel") > 0 ||
            index(low, "ctrl+c to interrupt") > 0) {
          exit 0
        }
      }
      exit 1
    }
  '
}

run_spinner() {
  local lockdir
  lockdir="$(spinner_lockdir)"

  if ! mkdir "$lockdir" 2>/dev/null; then
    if spinner_is_running "$lockdir"; then
      exit 0
    fi
    rm -rf "$lockdir" 2>/dev/null || true
    mkdir "$lockdir" 2>/dev/null || exit 0
  fi

  printf '%s\n' "$$" > "$lockdir/pid"
  trap 'rm -rf "$lockdir" 2>/dev/null || true' EXIT INT TERM HUP

  local frames=(⠋ ⠙ ⠹ ⠸ ⠼ ⠴ ⠦ ⠧ ⠇ ⠏)
  local idx=0
  local ticks=0
  local idle_once=" "

  while true; do
    if ! tmux set-option -gq @agent_spin "${frames[idx]}" \; refresh-client -S 2>/dev/null; then
      # refresh-client -S exits non-zero when detached; only stop if the server is gone.
      tmux has-session 2>/dev/null || break
    fi

    idx=$(( (idx + 1) % ${#frames[@]} ))
    ticks=$(( ticks + 1 ))

    if (( ticks % 5 == 0 )); then
      local working_count=0
      local next_idle_once=" "
      local list_out
      if ! list_out="$(tmux list-windows -a -F $'#{window_id}\x1f#{@agent_working}\x1f#{pane_current_command}\x1f#{window_name}\x1f#{pane_title}' 2>/dev/null)"; then
        break
      fi

      while IFS=$'\x1f' read -r wid working cmd wname ptitle; do
        [[ "$working" == "1" ]] || continue
        if [[ "$cmd" =~ ^(fish|bash|zsh|sh)$ && ! "$wname" =~ ^(agy|omp|claude|grok|codex)$ ]]; then
          tmux set-window-option -qu -t "$wid" @agent_working 2>/dev/null || true
          continue
        fi
        if pane_is_working "$wid" "$ptitle"; then
          working_count=$(( working_count + 1 ))
        elif [[ "$idle_once" == *" $wid "* ]]; then
          # Idle for 2 consecutive checks (~1.5s): e.g. user pressed Esc to interrupt.
          tmux set-window-option -qu -t "$wid" @agent_working 2>/dev/null || true
        else
          next_idle_once="${next_idle_once}${wid} "
          working_count=$(( working_count + 1 ))
        fi
      done <<< "$list_out"

      idle_once="$next_idle_once"

      if (( working_count == 0 )); then
        tmux set-option -gqu @agent_spin 2>/dev/null || true
        tmux refresh-client -S 2>/dev/null || true
        break
      fi
    fi

    sleep 0.15
  done
}

if [[ "${1:-}" == "--spinner" ]]; then
  run_spinner
  exit 0
fi

# Do nothing inside Herdr panes (Herdr tracks agent state via OSC 7501).
if [[ -n "${HERDR_PANE_ID:-}${HERDR_WORKSPACE_ID:-}${HERDR_ENV:-}" ]]; then
  printf '{}\n'
  exit 0
fi

if [[ -n "${TMUX:-}" && -n "${TMUX_PANE:-}" ]]; then
  wid="$(tmux display-message -p -t "$TMUX_PANE" '#{window_id}' 2>/dev/null || true)"
  if [[ -n "$wid" ]]; then
    lockdir="$(spinner_lockdir)"
    if spinner_is_running "$lockdir"; then
      tmux set-window-option -q -t "$wid" @agent_working 1 \; set-window-option -qu -t "$wid" @agent_done \; refresh-client -S 2>/dev/null || true
    else
      tmux set-window-option -q -t "$wid" @agent_working 1 \; set-window-option -qu -t "$wid" @agent_done \; set-option -gq @agent_spin "⠋" \; refresh-client -S 2>/dev/null || true
      ( "$0" --spinner ) </dev/null >/dev/null 2>&1 &
    fi
  fi
fi

printf '{}\n'
exit 0
