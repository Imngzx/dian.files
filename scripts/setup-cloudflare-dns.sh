#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SRC_CONF="$REPO_ROOT/system/systemd-resolved/cloudflare.conf"
DEST_DIR="/etc/systemd/resolved.conf.d"
DEST_CONF="$DEST_DIR/cloudflare.conf"

if ! command -v systemctl >/dev/null 2>&1; then
  echo "This script requires systemd (systemctl not found)." >&2
  exit 1
fi

echo "==> Installing Cloudflare DNS-over-TLS config to $DEST_CONF..."
sudo mkdir -p "$DEST_DIR"
sudo install -m 644 "$SRC_CONF" "$DEST_CONF"

echo "==> Enabling and restarting systemd-resolved..."
sudo systemctl enable --now systemd-resolved.service
sudo systemctl restart systemd-resolved.service

echo "==> Cloudflare DNS is configured:"
resolvectl dns
