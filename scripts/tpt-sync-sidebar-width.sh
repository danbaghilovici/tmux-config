#!/usr/bin/env bash
# Bridge for tmux-pane-tree: persist the sidebar width after mouse drags and
# terminal resizes, which fire window-layout-changed but not after-resize-pane.
set -euo pipefail

PLUGIN_DIR="$HOME/.config/tmux/plugins/tmux-pane-tree"

window_id="${1:-}"
if [ -z "$window_id" ]; then
  window_id="$(tmux display-message -p '#{window_id}' 2>/dev/null || true)"
fi
[ -n "$window_id" ] || exit 0

sidebar_pane="$(tmux list-panes -t "$window_id" -F '#{pane_id}|#{pane_title}' 2>/dev/null \
  | awk -F'|' '$2 == "Sidebar" { print $1; exit }')"
[ -n "$sidebar_pane" ] || exit 0

current="$(tmux display-message -p -t "$sidebar_pane" '#{pane_width}' 2>/dev/null || true)"
persisted="$(tmux show-options -gv @tmux_pane_tree_width 2>/dev/null || true)"
[ -n "$current" ] && [ "$current" != "$persisted" ] || exit 0

exec bash "$PLUGIN_DIR/scripts/features/sidebar/notify-sidebar.sh" "$sidebar_pane"
