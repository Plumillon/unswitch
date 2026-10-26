#!/bin/sh
# Forwards one Claude Code hook to `unswitch ingest`. The payload stays on stdin.
# Exits 0 whatever happens, so a missing or broken `unswitch` never affects a session.

event="$1"
for candidate in "$UNSWITCH_BIN" "$HOME/.local/bin/unswitch" "$(command -v unswitch 2>/dev/null)"; do
  if [ -n "$candidate" ] && [ -x "$candidate" ]; then
    "$candidate" ingest claude-code "$event" >/dev/null 2>&1
    exit 0
  fi
done
exit 0
