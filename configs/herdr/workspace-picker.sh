#!/usr/bin/env bash
set -euo pipefail

selection="$({
  herdr workspace list |
    jq -r '.result.workspaces[] | [.workspace_id, (.label // ("Workspace " + (.number | tostring))), (.tab_count | tostring + " tabs")] | @tsv'
} | fzf \
  --layout=reverse \
  --border=rounded \
  --border-label=' Workspaces ' \
  --prompt=' 󰍉  ' \
  --pointer='▶' \
  --marker='◆' \
  --no-multi)"

workspace_id="${selection%%$'\t'*}"
if [[ -n "$workspace_id" ]]; then
  herdr workspace focus "$workspace_id" >/dev/null
fi
