#!/usr/bin/env bash
# Mark the current tmux window as @agent_done=1 when an agent finishes in the background,
# and send a cross-platform desktop notification with sound.
# Compatible with agy Stop hooks (always prints {"decision":"allow"} on stdout) and other CLIs.
#
# Optional environment overrides:
#   TMUX_AGENT_NOTIFY=0   Disable desktop notification & sound
#   TMUX_AGENT_SOUND=...  Custom sound file path, macOS sound name (default: Glass), or "none"

# Do nothing inside Herdr panes (Herdr handles agent state & notifications via OSC 7501).
if [[ -n "${HERDR_PANE_ID:-}${HERDR_WORKSPACE_ID:-}${HERDR_ENV:-}" ]]; then
  printf '{"decision":"allow"}\n'
  exit 0
fi

play_linux_sound() {
  local sound="${TMUX_AGENT_SOUND:-}"
  [[ "$sound" == "none" ]] && return 0

  if [[ -z "$sound" ]]; then
    for candidate in \
      /usr/share/sounds/freedesktop/stereo/complete.oga \
      /usr/share/sounds/freedesktop/stereo/message-new-instant.oga \
      /usr/share/sounds/freedesktop/stereo/bell.oga; do
      if [[ -r "$candidate" ]]; then
        sound="$candidate"
        break
      fi
    done
  fi

  if [[ -n "$sound" && -r "$sound" ]]; then
    if command -v pw-play >/dev/null 2>&1; then
      pw-play "$sound" >/dev/null 2>&1 || true
    elif command -v paplay >/dev/null 2>&1; then
      paplay "$sound" >/dev/null 2>&1 || true
    elif command -v ffplay >/dev/null 2>&1; then
      ffplay -nodisp -autoexit -loglevel quiet "$sound" >/dev/null 2>&1 || true
    elif command -v aplay >/dev/null 2>&1; then
      aplay -q "$sound" >/dev/null 2>&1 || true
    fi
  elif command -v canberra-gtk-play >/dev/null 2>&1; then
    canberra-gtk-play -i complete >/dev/null 2>&1 || true
  fi
}

send_notification() {
  local title="$1"
  local body="$2"
  local os
  os="$(uname -s 2>/dev/null || printf '')"

  case "$os" in
    Darwin)
      local sound="${TMUX_AGENT_SOUND:-Glass}"
      if command -v osascript >/dev/null 2>&1; then
        if [[ "$sound" == "none" ]]; then
          osascript \
            -e 'on run argv' \
            -e 'display notification (item 1 of argv) with title (item 2 of argv)' \
            -e 'end run' \
            -- "$body" "$title" >/dev/null 2>&1 || true
        elif [[ -r "$sound" ]]; then
          osascript \
            -e 'on run argv' \
            -e 'display notification (item 1 of argv) with title (item 2 of argv)' \
            -e 'end run' \
            -- "$body" "$title" >/dev/null 2>&1 || true
          command -v afplay >/dev/null 2>&1 && afplay "$sound" >/dev/null 2>&1 || true
        else
          osascript \
            -e 'on run argv' \
            -e 'display notification (item 1 of argv) with title (item 2 of argv) sound name (item 3 of argv)' \
            -e 'end run' \
            -- "$body" "$title" "$sound" >/dev/null 2>&1 || true
        fi
      fi
      ;;
    Linux)
      if command -v notify-send >/dev/null 2>&1; then
        notify-send -a "tmux" -i "utilities-terminal" "$title" "$body" >/dev/null 2>&1 || true
        play_linux_sound
      elif [[ -n "${WSL_DISTRO_NAME:-}" ]] && command -v powershell.exe >/dev/null 2>&1; then
        TMUX_AGENT_TITLE="$title" TMUX_AGENT_BODY="$body" powershell.exe -NoProfile -NonInteractive -Command '
          Add-Type -AssemblyName System.Windows.Forms
          $n = New-Object System.Windows.Forms.NotifyIcon
          $n.Icon = [System.Drawing.SystemIcons]::Information
          $n.Visible = $true
          $n.ShowBalloonTip(4000, $env:TMUX_AGENT_TITLE, $env:TMUX_AGENT_BODY, [System.Windows.Forms.ToolTipIcon]::None)
          if ($env:TMUX_AGENT_SOUND -ne "none") { [System.Media.SystemSounds]::Asterisk.Play() }
          Start-Sleep -Milliseconds 500
          $n.Dispose()
        ' >/dev/null 2>&1 || true
      else
        play_linux_sound
      fi
      ;;
    MINGW*|MSYS*|CYGWIN*)
      if command -v powershell.exe >/dev/null 2>&1; then
        TMUX_AGENT_TITLE="$title" TMUX_AGENT_BODY="$body" powershell.exe -NoProfile -NonInteractive -Command '
          Add-Type -AssemblyName System.Windows.Forms
          $n = New-Object System.Windows.Forms.NotifyIcon
          $n.Icon = [System.Drawing.SystemIcons]::Information
          $n.Visible = $true
          $n.ShowBalloonTip(4000, $env:TMUX_AGENT_TITLE, $env:TMUX_AGENT_BODY, [System.Windows.Forms.ToolTipIcon]::None)
          if ($env:TMUX_AGENT_SOUND -ne "none") { [System.Media.SystemSounds]::Asterisk.Play() }
          Start-Sleep -Milliseconds 500
          $n.Dispose()
        ' >/dev/null 2>&1 || true
      fi
      ;;
  esac
}

should_notify=0
notify_title="Agent done"
notify_body=""

if [[ -n "${TMUX:-}" && -n "${TMUX_PANE:-}" ]]; then
  if IFS=$'\x1f' read -r sid wid wactive sattached sname wname ppath < <(
    tmux display-message -p -t "$TMUX_PANE" $'#{session_id}\x1f#{window_id}\x1f#{window_active}\x1f#{session_attached}\x1f#{session_name}\x1f#{window_name}\x1f#{pane_current_path}' 2>/dev/null
  ); then
    if [[ -n "$wid" ]]; then
      dir_base="${ppath##*/}"
      notify_body="${sname} · ${wname}"
      if [[ -n "$dir_base" && "$dir_base" != "$wname" && "$dir_base" != "$sname" ]]; then
        notify_body="${notify_body} (${dir_base})"
      fi

      if [[ "$wactive" == "1" && "$sattached" != "0" ]]; then
        # Still mark done and notify if the terminal client viewing this session is unfocused (e.g. user is in another app).
        if tmux list-clients -t "$sid" -F '#{client_flags}' 2>/dev/null | grep -q 'focused'; then
          tmux set-window-option -qu -t "$wid" @agent_working \; refresh-client -S 2>/dev/null || true
        else
          tmux set-window-option -q -t "$wid" @agent_done 1 \; set-window-option -qu -t "$wid" @agent_working \; refresh-client -S 2>/dev/null || true
          should_notify=1
        fi
      else
        tmux set-window-option -q -t "$wid" @agent_done 1 \; set-window-option -qu -t "$wid" @agent_working \; refresh-client -S 2>/dev/null || true
        should_notify=1
      fi
    fi
  fi
else
  notify_body="${PWD##*/}"
  should_notify=1
fi

if [[ "$should_notify" == "1" && "${TMUX_AGENT_NOTIFY:-1}" != "0" ]]; then
  ( send_notification "$notify_title" "$notify_body" ) </dev/null >/dev/null 2>&1 &
fi

printf '{"decision":"allow"}\n'
exit 0
