#!/usr/bin/env bash
set -euo pipefail

# Download the official prebuilt Dotter binary from GitHub Releases.
# Usage:
#   ./scripts/install-dotter.sh
#   DOTTER_INSTALL_DIR=/usr/local/bin ./scripts/install-dotter.sh

INSTALL_DIR="${DOTTER_INSTALL_DIR:-$HOME/.local/bin}"
DEST="$INSTALL_DIR/dotter"

os="$(uname -s)"
arch="$(uname -m)"

case "$os:$arch" in
  Linux:x86_64 | Linux:amd64)
    asset="dotter-linux-x64-musl"
    ;;
  Linux:aarch64 | Linux:arm64)
    asset="dotter-linux-arm64-musl"
    ;;
  Darwin:arm64 | Darwin:aarch64)
    asset="dotter-macos-arm64.arm"
    ;;
  *)
    echo "Unsupported platform for prebuilt binary: $os/$arch" >&2
    echo "Install via package manager instead (e.g. brew install dotter or cargo install dotter)." >&2
    exit 1
    ;;
esac

url="https://github.com/SuperCuber/dotter/releases/latest/download/$asset"

mkdir -p "$INSTALL_DIR"
tmp="$(mktemp "$INSTALL_DIR/.dotter.XXXXXX")"
trap 'rm -f "$tmp"' EXIT

echo "Downloading $asset from GitHub Releases..."
if command -v curl >/dev/null 2>&1; then
  curl -fsSL -o "$tmp" "$url"
elif command -v wget >/dev/null 2>&1; then
  wget -qO "$tmp" "$url"
else
  echo "Error: curl or wget is required." >&2
  exit 1
fi

chmod 755 "$tmp"
mv "$tmp" "$DEST"
trap - EXIT

echo "Installed: $DEST ($("$DEST" --version))"

case ":$PATH:" in
  *":$INSTALL_DIR:"*) ;;
  *)
    echo "Note: $INSTALL_DIR is not in your PATH. Add it to your shell config to run 'dotter' directly."
    ;;
esac
