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

install_fcitx5_pkgs() {
  echo "Installing fcitx5 packages via pacman..."
  sudo pacman -S --needed --noconfirm \
    fcitx5 \
    fcitx5-chinese-addons \
    fcitx5-configtool \
    fcitx5-gtk \
    fcitx5-mozc \
    fcitx5-qt \
    fcitx5-rime
}

install_fcitx5_themes() {
  echo "Installing fcitx5 themes to /usr/share/fcitx5/themes/..."
  sudo mkdir -p /usr/share/fcitx5/themes
  sudo cp -r "$REPO_ROOT/system/fcitx5-themes/"* /usr/share/fcitx5/themes/
  sudo chmod -R 755 /usr/share/fcitx5/themes/OriDark /usr/share/fcitx5/themes/OriLight
}

usage() {
  echo "Usage: $0 [keyd|fcitx5-pkgs|fcitx5-themes|pingfang|all]"
}

case "${1:-}" in
  keyd) install_keyd ;;
  fcitx5-pkgs) install_fcitx5_pkgs ;;
  fcitx5-themes) install_fcitx5_themes ;;
  pingfang) "$REPO_ROOT/scripts/install-fonts.sh" pingfang ;;
  all)
    install_keyd
    install_fcitx5_pkgs
    install_fcitx5_themes
    "$REPO_ROOT/scripts/install-fonts.sh" pingfang
    ;;
  *) usage; exit 1 ;;
esac
