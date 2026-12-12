#!/usr/bin/env bash
set -euo pipefail

KEY_ID="3056513887B78AEB"
KEY_FPR="EF925EA60F33D0CB85C44AD13056513887B78AEB"
KEYRING_URL="https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-keyring.pkg.tar.zst"
MIRRORLIST_URL="https://cdn-mirror.chaotic.cx/chaotic-aur/chaotic-mirrorlist.pkg.tar.zst"
PACMAN_CONF="/etc/pacman.conf"

if ! command -v pacman >/dev/null 2>&1; then
  echo "This script requires Arch Linux (pacman not found)." >&2
  exit 1
fi

echo "==> Importing Chaotic-AUR primary key ($KEY_ID)..."
if ! sudo pacman-key --recv-key "$KEY_ID" --keyserver keyserver.ubuntu.com; then
  echo "==> HKP keyserver failed; falling back to HTTPS key fetch..."
  tmp_key="$(mktemp)"
  trap 'rm -f "$tmp_key"' EXIT
  curl --proto "=https" -fsSL "https://keyserver.ubuntu.com/pks/lookup?op=get&search=0x${KEY_ID}" -o "$tmp_key"
  sudo pacman-key --add "$tmp_key"
fi

echo "==> Locally signing Chaotic-AUR key..."
sudo pacman-key --lsign-key "$KEY_FPR"

echo "==> Installing chaotic-keyring and chaotic-mirrorlist..."
sudo pacman -U --needed --noconfirm "$KEYRING_URL" "$MIRRORLIST_URL"

if grep -qE "^[[:space:]]*\[chaotic-aur\]" "$PACMAN_CONF"; then
  echo "==> [chaotic-aur] already present in $PACMAN_CONF."
else
  echo "==> Adding [chaotic-aur] to $PACMAN_CONF..."
  printf "\n[chaotic-aur]\nInclude = /etc/pacman.d/chaotic-mirrorlist\n" | sudo tee -a "$PACMAN_CONF" >/dev/null
fi

echo "==> Syncing pacman databases..."
sudo pacman -Sy

echo "==> Chaotic-AUR is ready! Sample packages:"
pacman -Sl chaotic-aur | head -n 5
