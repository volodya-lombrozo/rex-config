#!/bin/bash
# Invoked by init.lua in a floating Rex terminal pane.
set -euo pipefail

client_id=${1:?Missing Rex client ID}
origin_session=${2:?Missing Rex session ID}

if command -v rex >/dev/null 2>&1; then
  rex_cli=$(command -v rex)
else
  rex_cli="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
fi
for dependency in fzf jq; do
  if ! command -v "$dependency" >/dev/null 2>&1; then
    printf '%s is not installed or is not in PATH.\n' "$dependency" >&2
    exit 1
  fi
done

while true; do
  sessions=$("$rex_cli" ls --json | jq -r '.sessions[] | [.session_id, .label] | @tsv')
  [ -n "$sessions" ] || exit 0
  if selected=$(printf '%s\n' "$sessions" | fzf \
    --delimiter=$'\t' --with-nth=2.. --no-multi \
    --prompt='Active sessions: ' \
    --header='Enter: jump | x: close session and its processes | Esc: cancel' \
    --expect=enter,x); then
    key=${selected%%$'\n'*}
    row=${selected#*$'\n'}
    session_id=${row%%$'\t'*}
    [ -n "$session_id" ] || continue
    case "$key" in
      enter)
        "$rex_cli" -C "$client_id" do session.select "session_id=$session_id"
        exit 0
        ;;
      x)
        "$rex_cli" kill "$session_id"
        # Closing the hosting session also closes this picker.
        [ "$session_id" != "$origin_session" ] || exit 0
        ;;
    esac
  else
    status=$?
    case "$status" in
      1|130) exit 0 ;;
      *) exit "$status" ;;
    esac
  fi
done
