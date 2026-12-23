#!/usr/bin/env bash
# Sticky agent picker for herdr: up/down (or j/k) through agents in sidebar order, Enter to focus.
set -euo pipefail
export PATH="/opt/homebrew/bin:$PATH"
H="${HERDR_BIN_PATH:-herdr}"

ws=$("$H" workspace list | jq -c '[.result.workspaces[] | {key: .workspace_id, value: .label}] | from_entries')
tabs=$("$H" tab list | jq -c '[.result.tabs[] | {key: .tab_id, value: .label}] | from_entries')

rows=$("$H" agent list | jq -r --argjson ws "$ws" --argjson tabs "$tabs" '
  .result.agents | to_entries[] | .value as $a |
  ({working:"●", blocked:"▲", done:"✓", idle:"○"}[$a.agent_status] // "·") as $icon |
  [$a.pane_id,
   (if $a.focused then "1" else "0" end),
   "\($icon) \($ws[$a.workspace_id] // $a.workspace_id) · \($tabs[$a.tab_id] // "")",
   ($a.terminal_title_stripped // $a.agent)] | @tsv')

[ -z "$rows" ] && { echo "no agents"; sleep 1; exit 0; }

# 1-based position of the currently focused agent, so the cursor starts there
pos=$(awk -F'\t' '$2=="1"{print NR; exit}' <<<"$rows")
pos=${pos:-1}

choice=$(printf '%s\n' "$rows" | fzf \
  --no-input --reverse --no-sort --cycle \
  --delimiter=$'\t' --with-nth=3,4 \
  --bind "load:pos($pos)" \
  --bind 'j:down,k:up,q:abort' \
  --header 'up/down or j/k · enter: focus · esc/q: cancel') || exit 0

"$H" agent focus "$(cut -f1 <<<"$choice")" >/dev/null
