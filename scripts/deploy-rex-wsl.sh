#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WIN_APPDATA="$(cmd.exe /c echo %APPDATA% 2>/dev/null | tr -d '\r')"
WIN_LOCALAPPDATA="$(cmd.exe /c echo %LOCALAPPDATA% 2>/dev/null | tr -d '\r')"
TARGET_DIR="$(wslpath "$WIN_APPDATA")/rex"
THEME_TARGET="$TARGET_DIR/themes/noctalia"
WIN_THEME_PATH="$WIN_APPDATA\\rex\\themes\\noctalia"
REX_EXE="$(wslpath "$WIN_LOCALAPPDATA")/Superlogical/Rex/bin/rex.exe"

mkdir -p "$TARGET_DIR/themes"
cp -L "$REPO_ROOT/configs/rex/init.lua" "$TARGET_DIR/init.lua"
cp -L "$REPO_ROOT/configs/rex/themes/noctalia" "$THEME_TARGET"
echo "Deployed rex config to $TARGET_DIR/init.lua"
echo "Deployed Ghostty noctalia theme to $THEME_TARGET"

if [[ -x "$REX_EXE" ]]; then
  if "$REX_EXE" do client.theme.import "path=$WIN_THEME_PATH" 2>/dev/null; then
    echo "Imported noctalia theme into Rex"
  else
    echo "Note: could not auto-import into Rex (is Rex running?)."
    echo "Import manually via Settings -> Themes -> Import Theme: $WIN_THEME_PATH"
  fi
else
  echo "Import into Rex via Settings -> Themes -> Import Theme: $WIN_THEME_PATH"
fi
