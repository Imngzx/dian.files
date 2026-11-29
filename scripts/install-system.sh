#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

install_keyd() {
  echo "Installing keyd config to /etc/keyd/default.conf..."
  sudo mkdir -p /etc/keyd
  sudo install -m 644 "$REPO_ROOT/system/keyd/default.conf" /etc/keyd/default.conf
  sudo systemctl enable --now keyd
  sudo keyd reload
}

install_fcitx5_themes() {
  echo "Installing fcitx5 themes to /usr/share/fcitx5/themes/..."
  sudo mkdir -p /usr/share/fcitx5/themes
  sudo cp -r "$REPO_ROOT/system/fcitx5-themes/"* /usr/share/fcitx5/themes/
  sudo chmod -R 755 /usr/share/fcitx5/themes/OriDark /usr/share/fcitx5/themes/OriLight
}

install_pingfang() {
  local font_root="/usr/share/fonts"
  local repo_url="https://github.com/witt-bit/applePingFangFonts.git"
  local temp_dir
  temp_dir="$(mktemp -d)"
  trap 'rm -rf "$temp_dir"' RETURN

  echo "Cloning PingFang fonts..."
  git clone --depth=1 "$repo_url" "$temp_dir"
  sudo mkdir -p "$font_root"
  for font_dir in pingFang pingFangRelaxed pingFangUI; do
    sudo rm -rf "$font_root/$font_dir"
    sudo cp -rf "$temp_dir/$font_dir" "$font_root/$font_dir"
  done
  sudo fc-cache -f "$font_root"
}

usage() {
  echo "Usage: $0 [keyd|fcitx5-themes|pingfang|all]"
}

case "${1:-}" in
  keyd) install_keyd ;;
  fcitx5-themes) install_fcitx5_themes ;;
  pingfang) install_pingfang ;;
  all)
    install_keyd
    install_fcitx5_themes
    install_pingfang
    ;;
  *) usage; exit 1 ;;
esac
