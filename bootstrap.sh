#!/usr/bin/env bash
# New-machine setup for this tmux config. Idempotent — safe to re-run.
set -euo pipefail

CONFIG_DIR="$HOME/.config/tmux"
PLUGIN_DIR="$CONFIG_DIR/plugins/tmux-pane-tree"

if ! command -v tmux >/dev/null 2>&1; then
  if ! command -v brew >/dev/null 2>&1; then
    echo "error: tmux is not installed and Homebrew is missing — install https://brew.sh first" >&2
    exit 1
  fi
  brew install tmux
fi

command -v python3 >/dev/null 2>&1 || echo "warning: python3 not found — the sidebar UI needs it" >&2

if [ ! -d "$PLUGIN_DIR" ]; then
  git clone https://github.com/sandudorogan/tmux-pane-tree "$PLUGIN_DIR"
fi

# Agent status-badge hooks (Claude Code/Codex/OpenCode/Kiro). Cursor and Pi
# outputs go to a throwaway dir so absent tools don't get config files.
SCRATCH="$(mktemp -d)"
CURSOR_HOOKS="$SCRATCH/cursor-hooks.json" PI_EXTENSION="$SCRATCH/pi-ext.ts" \
  bash "$PLUGIN_DIR/scripts/features/hooks/install-agent-hooks.sh"
rm -rf "$SCRATCH"

echo "done — start tmux, or reload a running server with:"
echo "  tmux source-file ~/.config/tmux/tmux.conf"
