#!/usr/bin/env bash
# Settings dialog for tmux-pane-tree: `prefix + S` opens a display-menu;
# invoked with an action arg it applies the change, persists it to
# pane-tree-settings.conf, and re-opens the menu.
set -euo pipefail

PLUGIN_SB="$HOME/.config/tmux/plugins/tmux-pane-tree/scripts/features/sidebar"
SETTINGS_FILE="$HOME/.config/tmux/pane-tree-settings.conf"
SELF="$HOME/.config/tmux/scripts/tpt-settings-menu.sh"

get_opt() {
  local value
  value="$(tmux show-options -gv "$1" 2>/dev/null || true)"
  printf '%s\n' "${value:-$2}"
}

current_enabled() { get_opt @tmux_sidebar_enabled 1; }
current_width()   { get_opt @tmux_pane_tree_width 25; }
current_icons()   { get_opt @tmux_pane_tree_icon_theme auto; }

sidebar_panes() {
  tmux list-panes -a -F '#{pane_id}|#{pane_title}|#{window_id}' 2>/dev/null \
    | awk -F'|' '$2 == "Sidebar" { print $1 "|" $3 }'
}

write_settings() {
  mkdir -p "$(dirname "$SETTINGS_FILE")"
  cat > "$SETTINGS_FILE" <<EOF
set -g @tmux_sidebar_enabled $(current_enabled)
set -g @tmux_pane_tree_width $(current_width)
set -g @tmux_pane_tree_icon_theme $(current_icons)
EOF
}

toggle_default() {
  if [ "$(current_enabled)" = "1" ]; then
    # close-sidebar.sh sets @tmux_sidebar_enabled 0 itself, before killing
    # panes, so the plugin's kill-pane hook can't misfire
    bash "$PLUGIN_SB/close-sidebar.sh" || true
    tmux set-option -g @tmux_sidebar_enabled 0
  else
    tmux set-option -g @tmux_sidebar_enabled 1
    bash "$PLUGIN_SB/ensure-sidebar-pane.sh" 2>/dev/null || true
  fi
}

apply_width() {
  local arg="${1:-}" cur new
  cur="$(current_width)"
  [[ "$cur" =~ ^[0-9]+$ ]] || cur=25
  case "$arg" in
    +5) new=$((cur + 5)) ;;
    -5) new=$((cur - 5)) ;;
    *)  new="$arg" ;;
  esac
  [[ "$new" =~ ^[0-9]+$ ]] || { echo "invalid width: $arg" >&2; exit 1; }
  (( new < 15 )) && new=15
  (( new > 80 )) && new=80
  tmux set-option -g @tmux_pane_tree_width "$new"
  local entry pane_id synced=0
  while IFS= read -r entry; do
    [ -n "$entry" ] || continue
    pane_id="${entry%%|*}"
    tmux resize-pane -t "$pane_id" -x "$new" 2>/dev/null || true
    if [ "$synced" = "0" ]; then
      bash "$PLUGIN_SB/notify-sidebar.sh" "$pane_id" 2>/dev/null || true
      synced=1
    fi
  done <<< "$(sidebar_panes)"
}

apply_icons() {
  local theme="${1:-}"
  case "$theme" in
    ascii|unicode|nerdfont|auto) ;;
    *) echo "invalid icon theme: $theme" >&2; exit 1 ;;
  esac
  tmux set-option -g @tmux_pane_tree_icon_theme "$theme"
  # The sidebar UI reads the theme at startup: reload open sidebars via
  # respawn-pane -k (no kill hook fires, tracking preserved, UI re-reads theme).
  bash "$PLUGIN_SB/reload-sidebar-panes.sh" || true
}

show_menu() {
  local enabled width icons state
  enabled="$(current_enabled)"
  width="$(current_width)"
  icons="$(current_icons)"
  if [ "$enabled" = "1" ]; then state="on"; else state="off"; fi
  tmux display-menu -T "#[align=centre] Pane Tree Settings " \
    "Sidebar default [$state]" d "run-shell '$SELF toggle-default'" \
    "" \
    "-Width: $width" "" "" \
    " Wider (+5)"    w "run-shell '$SELF width +5'" \
    " Narrower (-5)" n "run-shell '$SELF width -5'" \
    " Preset 25"     1 "run-shell '$SELF width 25'" \
    " Preset 35"     2 "run-shell '$SELF width 35'" \
    " Preset 45"     3 "run-shell '$SELF width 45'" \
    "" \
    "-Icons: $icons" "" "" \
    " ascii"    a "run-shell '$SELF icons ascii'" \
    " unicode"  u "run-shell '$SELF icons unicode'" \
    " nerdfont" f "run-shell '$SELF icons nerdfont'" \
    " auto"     o "run-shell '$SELF icons auto'"
}

main() {
  case "${1:-}" in
    "")             [ -f "$SETTINGS_FILE" ] || write_settings
                    show_menu; exit 0 ;;
    toggle-default) toggle_default ;;
    width)          apply_width "${2:-}" ;;
    icons)          apply_icons "${2:-}" ;;
    *) echo "usage: $SELF [toggle-default|width <N|+5|-5>|icons <theme>]" >&2; exit 1 ;;
  esac
  write_settings
  [ "${TPT_NO_MENU:-0}" = "1" ] || show_menu
}

main "$@"
