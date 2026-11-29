#!/usr/bin/env bash
set -euo pipefail

if [[ ${1:-} == "--preview" ]]; then
  target=${2:-}
  if [[ -z $target || ! -e $target ]]; then
    exit 0
  fi

  if command -v bat >/dev/null 2>&1; then
    exec bat --style=numbers --color=always --line-range :500 -- "$target"
  fi
  if command -v batcat >/dev/null 2>&1; then
    exec batcat --style=numbers --color=always --line-range :500 -- "$target"
  fi

  mime_type=$(file --brief --mime-type -- "$target" 2>/dev/null || true)
  case $mime_type in
    text/*|application/json|application/toml|application/xml|application/javascript)
      awk 'NR <= 500 { print }' "$target"
      ;;
    *)
      file --brief -- "$target"
      ;;
  esac
  exit 0
fi

command -v fd >/dev/null 2>&1 || {
  printf 'file-picker: fd is required\n' >&2
  exit 1
}
command -v fzf >/dev/null 2>&1 || {
  printf 'file-picker: fzf is required\n' >&2
  exit 1
}

script_path=$(readlink -f -- "$0")
root=${HERDR_ACTIVE_PANE_CWD:-$PWD}
[[ -d $root ]] || root=$PWD
cd -- "$root"
selected=$(fd --type f --hidden --exclude .git . 2>/dev/null | fzf \
  --height=100% \
  --layout=reverse \
  --border=rounded \
  --border-label=' Files ' \
  --prompt=' 󰈔  ' \
  --pointer='▶' \
  --marker='◆' \
  --info=inline \
  --preview-window='right,60%,border-left,~3' \
  --preview="$script_path --preview {}" \
  --bind='ctrl-/:toggle-preview' \
  --no-multi) || exit 0

[[ -n $selected ]] || exit 0

editor_spec=${VISUAL:-${EDITOR:-nvim}}
if [[ -z $editor_spec || $editor_spec == "true" || $editor_spec == ":" ]]; then
  editor_spec=nvim
fi
read -r -a editor_command <<< "$editor_spec"
printf -v editor_command_line '%q ' "${editor_command[@]}"
printf -v selected_quoted '%q' "$selected"
command_line="${editor_command_line}${selected_quoted}"

case ${FILE_PICKER_FLOAT:-} in
  herdr)
    herdr_bin=${HERDR_BIN_PATH:-herdr}
    [[ -n ${HERDR_ACTIVE_PANE_ID:-} ]] || {
      printf 'file-picker: Herdr did not provide an active pane\n' >&2
      exit 1
    }
    "$herdr_bin" pane run "$HERDR_ACTIVE_PANE_ID" "$command_line" >/dev/null
    ;;
  tmux)
    target_pane=${2:-$(tmux display-message -p '#{pane_id}')}
    [[ -n $target_pane ]] || exit 1
    tmux send-keys -t "$target_pane" "$command_line" C-m
    ;;
  *)
    exec "${editor_command[@]}" "$selected"
    ;;
esac
