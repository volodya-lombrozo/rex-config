#!/bin/bash
# Invoked by init.lua in a floating Rex terminal pane.
set -eu

client_id=${1:?Missing Rex client ID}
origin_session=${2:?Missing Rex session ID}

# Rex terminals normally include rex in PATH. The app bundle is a macOS fallback.
if command -v rex >/dev/null 2>&1; then
  rex_cli=$(command -v rex)
else
  rex_cli="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
fi
if ! command -v fzf >/dev/null 2>&1; then
  printf 'fzf is not installed or is not in PATH.\n' >&2
  exit 1
fi

# Keep the same roots, depth, and candidate order as the tmux picker.
# fzf runs directly in this terminal, so --tmux is unnecessary.
if selected=$(/usr/bin/find "$HOME/Workspace" "$HOME/Documents" "$HOME/.config" "$HOME/.claude" "$HOME/Legal" \
  -mindepth 0 -maxdepth 3 -type d | fzf --prompt="Choose a project: "); then
  "$rex_cli" -C "$client_id" -s "$origin_session" do select_project_session "dir=$selected"
else
  status=$?
  case "$status" in
    1|130) exit 0 ;;
    *) exit "$status" ;;
  esac
fi
