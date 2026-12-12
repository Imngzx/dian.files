#!/usr/bin/env bash
set -euo pipefail

install_plugin() {
  local dir="$1"
  local url="$2"
  if [[ -d "$dir/.git" ]]; then
    echo "Updating $(basename "$dir")..."
    git -C "$dir" pull --ff-only
  else
    echo "Cloning $(basename "$dir")..."
    mkdir -p "$(dirname "$dir")"
    git clone --depth=1 --recursive "$url" "$dir"
  fi
}

install_plugin "$HOME/.tmux/plugins/tpm" "https://github.com/tmux-plugins/tpm"
install_plugin "$HOME/.tmux/plugins/tmux-which-key" "https://github.com/alexwforsythe/tmux-which-key"
install_plugin "$HOME/.tmux/plugins/tmux-resurrect" "https://github.com/tmux-plugins/tmux-resurrect"
install_plugin "$HOME/.tmux/plugins/tmux-continuum" "https://github.com/tmux-plugins/tmux-continuum"
