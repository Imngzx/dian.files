#!/usr/bin/env bash
set -euo pipefail

IFS=$'\t' read -r pct model < <(
  jq -r '[((.context_window.used_percentage // 0) | floor | tostring), (.model.display_name // "")] | @tsv' 2>/dev/null || printf '0\t\n'
)

pct=${pct:-0}
if (( pct >= 85 )); then
  color='\033[31m'
elif (( pct >= 60 )); then
  color='\033[33m'
else
  color='\033[32m'
fi
reset='\033[0m'

if [[ -n "${model:-}" ]]; then
  printf '%bctx %s%%%b | %s\n' "$color" "$pct" "$reset" "$model"
else
  printf '%bctx %s%%%b\n' "$color" "$pct" "$reset"
fi
