#!/usr/bin/env bash
set -euo pipefail

# Sync ASUS Aura keyboard RGB to Noctalia's wallpaper accent color.
# Safely no-ops on non-ASUS machines and unsupported ASUS laptops (e.g. FX503VM).

# 1. Require asusctl and an active asusd daemon
command -v asusctl >/dev/null 2>&1 || exit 0
if command -v systemctl >/dev/null 2>&1; then
  systemctl is-active --quiet asusd 2>/dev/null || exit 0
fi

# 2. Verify this laptop actually exposes Aura RGB with Breathe mode support
#    (blocks monochrome-backlight ASUS models even if asusctl is installed)
supported="$(asusctl info --show-supported 2>/dev/null || true)"
grep -qi 'Supported Aura Modes' <<<"$supported" || exit 0
grep -qi 'Breathe' <<<"$supported" || exit 0

# 3. Extract primary accent hex color from Noctalia's generated Umbriel theme
THEME_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel/noctalia.toml"
[[ -r "$THEME_FILE" ]] || exit 0

color="$(awk -F'#' '/^accent_primary/{print substr($2,1,6); exit}' "$THEME_FILE")"
[[ "$color" =~ ^[0-9A-Fa-f]{6}$ ]] || exit 0

asusctl aura effect breathe --colour "$color" --colour2 000000 --speed low >/dev/null 2>&1 || true
