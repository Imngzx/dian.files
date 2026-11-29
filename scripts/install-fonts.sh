#!/usr/bin/env bash
set -euo pipefail

FONT_USER_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/fonts"

install_jetbrains_mono() {
  local target_dir="$FONT_USER_ROOT/jetbrains-mono"
  local src_url="https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip"
  local tmp_file
  tmp_file="$(mktemp)"
  trap 'rm -f "$tmp_file"' RETURN

  echo "Installing JetBrainsMono Nerd Font..."
  mkdir -p "$FONT_USER_ROOT"
  rm -rf "$target_dir"
  mkdir -p "$target_dir"
  wget -q --show-progress "$src_url" -O "$tmp_file"
  unzip -q -o "$tmp_file" -d "$target_dir"
  fc-cache -f "$target_dir"
}

install_maple_mono() {
  local target_dir="$FONT_USER_ROOT/maple-font"
  local tmp_file download_url
  tmp_file="$(mktemp)"
  trap 'rm -f "$tmp_file"' RETURN

  echo "Fetching latest Maple Mono NF CN release URL..."
  download_url="$(curl -s https://api.github.com/repos/subframe7536/maple-font/releases/latest | grep "browser_download_url.*MapleMono-NF-CN-unhinted.zip" | cut -d '"' -f 4)"
  if [ -z "$download_url" ]; then
    echo "Failed to resolve Maple Mono download URL." >&2
    return 1
  fi

  mkdir -p "$FONT_USER_ROOT"
  rm -rf "$target_dir"
  mkdir -p "$target_dir"
  wget -q --show-progress "$download_url" -O "$tmp_file"
  unzip -q -o "$tmp_file" -d "$target_dir"
  fc-cache -f "$target_dir"
}

install_google_sans_flex() {
  local target_dir="$FONT_USER_ROOT/google-sans-flex"
  local src_url="https://github.com/end-4/google-sans-flex.git"

  echo "Installing Google Sans Flex..."
  mkdir -p "$FONT_USER_ROOT"
  rm -rf "$target_dir"
  git clone --depth=1 "$src_url" "$target_dir"
  rm -rf "$target_dir/.git"
  fc-cache -f "$target_dir"
}

install_pingfang() {
  local font_root="/usr/share/fonts"
  local repo_url="https://github.com/witt-bit/applePingFangFonts.git"
  local temp_dir
  temp_dir="$(mktemp -d)"
  trap 'rm -rf "$temp_dir"' RETURN

  echo "Installing PingFang fonts to $font_root..."
  git clone --depth=1 "$repo_url" "$temp_dir"
  sudo mkdir -p "$font_root"
  for font_dir in pingFang pingFangRelaxed pingFangUI; do
    sudo rm -rf "$font_root/$font_dir"
    sudo cp -rf "$temp_dir/$font_dir" "$font_root/$font_dir"
  done
  sudo fc-cache -f "$font_root"
}

usage() {
  echo "Usage: $0 [jetbrains-mono|maple-mono|google-sans-flex|pingfang|all]"
}

case "${1:-}" in
  jetbrains-mono) install_jetbrains_mono ;;
  maple-mono) install_maple_mono ;;
  google-sans-flex) install_google_sans_flex ;;
  pingfang) install_pingfang ;;
  all)
    install_jetbrains_mono
    install_maple_mono
    install_google_sans_flex
    install_pingfang
    ;;
  *) usage; exit 1 ;;
esac
