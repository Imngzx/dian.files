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

# 3. Prefer Noctalia's raw wallpaper seed (`source_color` from user template `kbd_rgb`)
#    which matches the actual wallpaper far more closely than pastelized M3 `primary`.
#    Fall back to Umbriel's `accent_primary` if the template output doesn't exist yet.
SOURCE_COLOR_FILE="${XDG_CACHE_HOME:-$HOME/.cache}/noctalia/kbd-rgb.hex"
THEME_FILE="${XDG_CONFIG_HOME:-$HOME/.config}/umbriel/noctalia.toml"
color=""
if [[ -r "$SOURCE_COLOR_FILE" ]]; then
  color="$(tr -d '#[:space:]' <"$SOURCE_COLOR_FILE" | cut -c1-6)"
fi
if [[ ! "$color" =~ ^[0-9A-Fa-f]{6}$ && -r "$THEME_FILE" ]]; then
  color="$(awk -F'#' '/^accent_primary/{print substr($2,1,6); exit}' "$THEME_FILE")"
fi
[[ "$color" =~ ^[0-9A-Fa-f]{6}$ ]] || exit 0

# Normalize brightness (V = 1.0) so dark seed colors aren't dim on keyboard LEDs,
# and apply a gentle saturation curve (s^0.7) instead of flattening every color to one
# fixed saturation, preserving distinct hues and saturation differences across wallpapers.
vivid_color="$(awk -v hex="$color" '
  function hex2dec(s,   i, c, v, digits) {
    digits = "0123456789abcdef"
    s = tolower(s)
    v = 0
    for (i = 1; i <= length(s); i++) {
      c = index(digits, substr(s, i, 1)) - 1
      v = v * 16 + c
    }
    return v
  }
  BEGIN {
    r = hex2dec(substr(hex, 1, 2)) / 255
    g = hex2dec(substr(hex, 3, 2)) / 255
    b = hex2dec(substr(hex, 5, 2)) / 255

    max = (r > g ? (r > b ? r : b) : (g > b ? g : b))
    min = (r < g ? (r < b ? r : b) : (g < b ? g : b))
    d = max - min

    if (max == 0 || d / max < 0.05) {
      printf "ffffff\n"
      exit
    }

    if (max == r)      h = (g - b) / d + (g < b ? 6 : 0)
    else if (max == g) h = (b - r) / d + 2
    else               h = (r - g) / d + 4

    s_in = d / max
    s = exp(0.7 * log(s_in))
    if (s > 1.0) s = 1.0
    v = 1.0
    c = v * s
    hm = h - 2 * int(h / 2)
    diff = hm - 1
    if (diff < 0) diff = -diff
    x = c * (1 - diff)
    m = v - c

    if      (h < 1) { r1 = c; g1 = x; b1 = 0 }
    else if (h < 2) { r1 = x; g1 = c; b1 = 0 }
    else if (h < 3) { r1 = 0; g1 = c; b1 = x }
    else if (h < 4) { r1 = 0; g1 = x; b1 = c }
    else if (h < 5) { r1 = x; g1 = 0; b1 = c }
    else            { r1 = c; g1 = 0; b1 = x }

    printf "%02x%02x%02x\n", int((r1 + m) * 255 + 0.5), int((g1 + m) * 255 + 0.5), int((b1 + m) * 255 + 0.5)
  }
')"

asusctl aura effect breathe --colour "$vivid_color" --colour2 000000 --speed low >/dev/null 2>&1 || true
