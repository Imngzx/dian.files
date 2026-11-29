#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

install_keyd() {
  echo "Installing keyd config to /etc/keyd/default.conf..."
  sudo mkdir -p /etc/keyd
  sudo install -m 644 "$REPO_ROOT/system/keyd/default.conf" /etc/keyd/default.conf
  sudo install -m 755 "$REPO_ROOT/system/keyd/touchpad_toggle.sh" /etc/keyd/touchpad_toggle.sh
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

usage() {
  echo "Usage: $0 [chaotic-aur|keyd|fcitx5-pkgs|pingfang|all]"
}

case "${1:-}" in
  chaotic-aur) "$REPO_ROOT/scripts/setup-chaotic-aur.sh" ;;
  keyd) install_keyd ;;
  fcitx5-pkgs) install_fcitx5_pkgs ;;
  pingfang) "$REPO_ROOT/scripts/install-fonts.sh" pingfang ;;
  all)
    "$REPO_ROOT/scripts/setup-chaotic-aur.sh"
    install_keyd
    install_fcitx5_pkgs
    "$REPO_ROOT/scripts/install-fonts.sh" pingfang
    ;;
  *) usage; exit 1 ;;
esac
