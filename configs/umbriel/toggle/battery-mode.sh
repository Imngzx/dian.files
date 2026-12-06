#!/usr/bin/env bash
set -euo pipefail

TARGET="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel/toggle/battery_toggle.toml"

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

if [[ "$mode" == "ac" ]]; then
  profile="performance"
  brightness="100"
  content='[animation]
enabled = true

[appearance.blur]
passes = 4

[appearance.shadow]
enabled = true

[[window_rule]]
match.app_id = "^(com\\.mitchellh\\.ghostty|kitty|code|foot)$"
blur_optimized = false

[keybinds]
"Mod+Return" = { action = "spawn ghostty", repeat = false }
'
else
  profile="power-saver"
  brightness="40"
  content='[animation]
enabled = false

[appearance.blur]
passes = 1

[appearance.shadow]
enabled = false

[[window_rule]]
match.app_id = "^(com\\.mitchellh\\.ghostty|kitty|code|foot)$"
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

if command -v noctalia >/dev/null 2>&1; then
  (
    for _ in 1 2 3 4 5; do
      if noctalia msg brightness-set "$brightness" >/dev/null 2>&1; then
        exit 0
      fi
      sleep 1
    done
  ) &
fi
