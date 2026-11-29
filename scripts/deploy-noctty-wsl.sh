#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WIN_LOCALAPPDATA="$(cmd.exe /c echo %LOCALAPPDATA% 2>/dev/null | tr -d '\r')"
TARGET_DIR="$(wslpath "$WIN_LOCALAPPDATA")/noctty"

mkdir -p "$TARGET_DIR"
cp -rL "$REPO_ROOT/configs/noctty/." "$TARGET_DIR/"
echo "Deployed noctty config to $TARGET_DIR"
