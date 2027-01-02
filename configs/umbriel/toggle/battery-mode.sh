#!/usr/bin/env bash
set -euo pipefail

TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel/toggle/battery_toggle.toml"
STATE_DIR="${XDG_STATE_HOME:-$HOME/.local/state}/umbriel"
STATE_FILE="$STATE_DIR/ac_brightness.state"

read_sysfs_percent() {
  local dir cur max pct
  for dir in "$@"; do
    [[ -r "$dir/brightness" && -r "$dir/max_brightness" ]] || continue
    read -r cur < "$dir/brightness" || continue
    read -r max < "$dir/max_brightness" || continue
    if [[ "$cur" =~ ^[0-9]+$ && "$max" =~ ^[0-9]+$ && "$max" -gt 0 ]]; then
      if (( cur == 0 )); then
        pct=0
      else
        pct=$(( (cur * 100 + max - 1) / max ))
        (( pct > 100 )) && pct=100
      fi
      echo "$pct"
      return 0
    fi
  done
  return 1
}

read_sysfs_min_nonzero_percent() {
  local dir max pct
  for dir in "$@"; do
    [[ -r "$dir/max_brightness" ]] || continue
    read -r max < "$dir/max_brightness" || continue
    if [[ "$max" =~ ^[0-9]+$ && "$max" -gt 0 ]]; then
      pct=$(( (100 + max - 1) / max ))
      (( pct > 100 )) && pct=100
      echo "$pct"
      return 0
    fi
  done
  return 1
}

detect_mode() {
  local ps type online status found_mains=0

  for ps in /sys/class/power_supply/*; do
    [[ -r "$ps/type" ]] || continue
    read -r type < "$ps/type" || continue
    if [[ "$type" == "Mains" && -r "$ps/online" ]]; then
      found_mains=1
      read -r online < "$ps/online" || continue
      if [[ "$online" == "1" ]]; then
        echo "ac"
        return 0
      fi
    fi
  done

  if (( found_mains )); then
    echo "battery"
    return 0
  fi

  for ps in /sys/class/power_supply/*; do
    [[ -r "$ps/type" && -r "$ps/status" ]] || continue
    read -r type < "$ps/type" || continue
    if [[ "$type" == "Battery" ]]; then
      read -r status < "$ps/status" || continue
      if [[ "$status" == "Discharging" ]]; then
        echo "battery"
        return 0
      fi
    fi
  done

  echo "ac"
}

case "${1:-auto}" in
  ac|charging|plugged)
    mode="ac"
    ;;
  battery|discharging)
    mode="battery"
    ;;
  auto|"")
    mode="$(detect_mode)"
    ;;
  *)
    echo "Usage: $0 [ac|battery|auto]" >&2
    exit 1
    ;;
esac

target_screen=""
target_kbd=""

if [[ "$mode" == "ac" ]]; then
  profile="performance"
  if [[ -f "$STATE_FILE" ]]; then
    claimed="$STATE_DIR/.ac_brightness.claiming.$$"
    if mv "$STATE_FILE" "$claimed" 2>/dev/null; then
      while IFS='=' read -r key val; do
        [[ "$val" =~ ^[0-9]+$ ]] || continue
        case "$key" in
          screen) target_screen="$val" ;;
          kbd) target_kbd="$val" ;;
        esac
      done < "$claimed"
      rm -f "$claimed"
    fi
  fi
  content='[appearance.shadow]
enabled = true

[[window_rule]]
match.app_id = [
  "^com\\.mitchellh\\.ghostty$",
  "^kitty$",
  "^code$",
  "^foot$",
]
blur_optimized = false

[[layer_rule]]
match.namespace = [
  "^pollen-bar-[^\"]+$",
  "^pollen-notification$",
  "^pollen-panel$",
  "^pollen-attached-panel$",
  "^pollen-osd$",
  "^pollen-polkit$",
  "^pollen-screen-frame$",
  "^pollen-desktop-widget-[^\"]*$",
]
blur_optimized = false

[keybinds]
"Mod+Return" = { action = "spawn ghostty", repeat = false }
'
else
  profile="power-saver"
  cur_screen="$(read_sysfs_percent /sys/class/backlight/* || true)"
  cur_kbd="$(read_sysfs_percent /sys/class/leds/*kbd_backlight* || true)"
  min_kbd="$(read_sysfs_min_nonzero_percent /sys/class/leds/*kbd_backlight* || true)"
  mkdir -p "$STATE_DIR"
  if [[ ! -f "$STATE_FILE" ]]; then
    (
      set -C
      printf 'screen=%s\nkbd=%s\n' "$cur_screen" "$cur_kbd" > "$STATE_FILE"
    ) 2>/dev/null || true
  fi
  if [[ -z "$cur_screen" ]] || (( cur_screen > 40 )); then
    target_screen="40"
  fi
  min_kbd="${min_kbd:-1}"
  if [[ -z "$cur_kbd" ]] || (( cur_kbd > min_kbd )); then
    target_kbd="$min_kbd"
  fi
  content='[appearance.shadow]
enabled = false

[[window_rule]]
match.app_id = [
  "^com\\.mitchellh\\.ghostty$",
  "^kitty$",
  "^code$",
  "^foot$",
]
blur_optimized = true

[[layer_rule]]
match.namespace = [
  "^pollen-bar-[^\"]+$",
  "^pollen-notification$",
  "^pollen-panel$",
  "^pollen-attached-panel$",
  "^pollen-osd$",
  "^pollen-polkit$",
  "^pollen-screen-frame$",
  "^pollen-desktop-widget-[^\"]*$",
]
blur_optimized = true

[keybinds]
"Mod+Return" = { action = "spawn foot", repeat = false }
'
fi

if command -v powerprofilesctl >/dev/null 2>&1; then
  powerprofilesctl set "$profile" || true
fi

mkdir -p "$(dirname "$TARGET")"
tmp="$(mktemp "$(dirname "$TARGET")/.battery_toggle.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
printf '%s' "$content" > "$tmp"

if [[ ! -f "$TARGET" || -L "$TARGET" ]] || ! cmp -s "$tmp" "$TARGET"; then
  mv -f "$tmp" "$TARGET"
  trap - EXIT
  if command -v umbriel >/dev/null 2>&1; then
    umbriel msg config-reload >/dev/null 2>&1 || true
  fi
fi

if [[ -n "$target_screen" || -n "$target_kbd" ]] && command -v pollen-msg >/dev/null 2>&1; then
  (
    for _ in 1 2 3 4 5; do
      if pollen-msg status >/dev/null 2>&1; then
        if [[ -n "$target_screen" ]]; then
          pollen-msg brightness-set "$target_screen" >/dev/null 2>&1 || true
        fi
        if [[ -n "$target_kbd" ]]; then
          pollen-msg keyboard-backlight-set "$target_kbd" >/dev/null 2>&1 || true
        fi
        exit 0
      fi
      sleep 1
    done
  ) </dev/null >/dev/null 2>&1 &
fi
