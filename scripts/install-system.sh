#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

is_native_linux() {
  [[ "$(uname -s)" == "Linux" ]] || return 1
  [[ -z "${WSL_DISTRO_NAME:-}" && -z "${WSL_INTEROP:-}" ]] || return 1
  ! grep -qiE 'microsoft|wsl' /proc/version 2>/dev/null
}

install_keyd() {
  echo "Installing keyd config to /etc/keyd/default.conf..."
  sudo mkdir -p /etc/keyd
  sudo install -m 644 "$REPO_ROOT/system/keyd/default.conf" /etc/keyd/default.conf
  sudo install -m 755 "$REPO_ROOT/system/keyd/touchpad_toggle.sh" /etc/keyd/touchpad_toggle.sh
  sudo systemctl enable --now keyd
  sudo keyd reload
}

install_intel_undervolt() {
  if ! is_native_linux; then
    echo "Skipping intel-undervolt: only supported on native Linux (not Windows, WSL, or macOS)."
    return 0
  fi

  if ! grep -q 'GenuineIntel' /proc/cpuinfo 2>/dev/null; then
    echo "Skipping intel-undervolt: Intel CPU not detected."
    return 0
  fi

  if command -v pacman >/dev/null 2>&1; then
    echo "Installing intel-undervolt via pacman..."
    sudo pacman -S --needed --noconfirm intel-undervolt
  fi

  echo "Installing intel-undervolt config to /etc/intel-undervolt.conf..."
  sudo install -m 644 "$REPO_ROOT/system/intel-undervolt/intel-undervolt.conf" /etc/intel-undervolt.conf
  sudo systemctl enable --now intel-undervolt.service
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
  echo "Usage: $0 [chaotic-aur|cloudflare-dns|keyd|intel-undervolt|fcitx5-pkgs|pingfang|all]"
}

case "${1:-}" in
  chaotic-aur) "$REPO_ROOT/scripts/setup-chaotic-aur.sh" ;;
  cloudflare-dns) "$REPO_ROOT/scripts/setup-cloudflare-dns.sh" ;;
  keyd) install_keyd ;;
  intel-undervolt) install_intel_undervolt ;;
  fcitx5-pkgs) install_fcitx5_pkgs ;;
  pingfang) "$REPO_ROOT/scripts/install-fonts.sh" pingfang ;;
  all)
    "$REPO_ROOT/scripts/setup-chaotic-aur.sh"
    "$REPO_ROOT/scripts/setup-cloudflare-dns.sh"
    install_keyd
    install_intel_undervolt
    install_fcitx5_pkgs
    "$REPO_ROOT/scripts/install-fonts.sh" pingfang
    ;;
  *) usage; exit 1 ;;
esac
