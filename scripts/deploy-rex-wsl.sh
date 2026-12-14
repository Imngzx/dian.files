#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WIN_APPDATA="$(cmd.exe /c echo %APPDATA% 2>/dev/null | tr -d '\r')"
TARGET_DIR="$(wslpath "$WIN_APPDATA")/rex"

mkdir -p "$TARGET_DIR"
cp -L "$REPO_ROOT/configs/rex/init.lua" "$TARGET_DIR/init.lua"
echo "Deployed rex config to $TARGET_DIR/init.lua"
