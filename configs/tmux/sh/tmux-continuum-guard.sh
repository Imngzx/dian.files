#!/usr/bin/env bash
set -u

action=${1:-}
socket_path=${2:-}

if [[ -n "$socket_path" ]]; then
  tmux_cmd=(tmux -S "$socket_path")
else
  tmux_cmd=(tmux)
fi

state_dir="${XDG_DATA_HOME:-$HOME/.local/share}/tmux"
marker_file="$state_dir/clean-exit"
lock_file="$state_dir/save.lock"

save_state_now() {
  # Avoid overwriting the saved snapshot while continuum is still restoring.
  local restore_on='' start_time=0 save_script='' now
  IFS=$'\x1f' read -r restore_on start_time save_script < <(
    "${tmux_cmd[@]}" display-message -p $'#{@continuum-restore}\x1f#{start_time}\x1f#{@resurrect-save-script-path}' 2>/dev/null
  ) || true

  if [[ "$restore_on" = 'on' ]]; then
    now="${EPOCHSECONDS:-$(date +%s)}"
    if [[ "${start_time:-0}" -gt 0 ]] && [[ $((now - start_time)) -lt 3 ]]; then
      return 0
    fi
    if pgrep -f 'tmux-resurrect/scripts/restore\.sh' >/dev/null 2>&1; then
      return 0
    fi
  fi

  [[ -n "$save_script" ]] && [[ -x "$save_script" ]] || return 0

  mkdir -p "$state_dir"
  if command -v flock >/dev/null 2>&1; then
    (
      flock -n 9 || exit 0
      "$save_script" quiet >/dev/null 2>&1 || true
    ) 9>"$lock_file"
  else
    "$save_script" quiet >/dev/null 2>&1 || true
  fi
}

case $action in
  startup)
    checked=''
    skip=''
    IFS=$'\x1f' read -r checked skip < <(
      "${tmux_cmd[@]}" display-message -p $'#{@continuum_guard_checked}\x1f#{@continuum_guard_skip}' 2>/dev/null
    ) || true
    if [[ "$checked" = '1' ]]; then
      if [[ "$skip" = '1' ]]; then
        "${tmux_cmd[@]}" set-option -g @continuum-restore 'off' >/dev/null 2>&1 || true
      fi
      exit 0
    fi

    if [[ -f "$marker_file" ]]; then
      rm -f "$marker_file"
      "${tmux_cmd[@]}" set-option -g @continuum_guard_checked 1 \; set-option -g @continuum_guard_skip 1 \; set-option -g @continuum-restore 'off' >/dev/null 2>&1 || true
    else
      "${tmux_cmd[@]}" set-option -g @continuum_guard_checked 1 >/dev/null 2>&1 || true
    fi
    ;;

  save)
    sessions=$("${tmux_cmd[@]}" list-sessions -F '#{session_id}' 2>/dev/null || true)
    [[ -n "$sessions" ]] || exit 0
    save_state_now
    ;;

  on-session-closed)
    sessions=$("${tmux_cmd[@]}" list-sessions -F '#{session_id}' 2>/dev/null || true)
    if [[ -n "$sessions" ]]; then
      save_state_now
      exit 0
    fi

    mkdir -p "$state_dir"
    : > "$marker_file"
    "${tmux_cmd[@]}" kill-server >/dev/null 2>&1 || true
    ;;
esac
