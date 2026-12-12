#!/usr/bin/env bash
# Run the project's Godot binary. Usage: scripts/godot.sh <godot args...>
#
# Resolution order for the binary:
#   1. $GODOT_BIN (set it in .claude/settings.local.json -> "env", or your shell)
#   2. `godot` / `godot4` on PATH
# On Windows prefer the *_console.exe build: it prints to stdout, the GUI build does not.
set -euo pipefail

resolve_godot() {
  if [[ -n "${GODOT_BIN:-}" ]]; then
    if [[ -x "$GODOT_BIN" ]]; then printf '%s\n' "$GODOT_BIN"; return 0; fi
    echo "GODOT_BIN is set but not executable: $GODOT_BIN" >&2
    return 1
  fi
  local c
  for c in godot godot4; do
    if command -v "$c" >/dev/null 2>&1; then command -v "$c"; return 0; fi
  done
  echo "Godot not found. Set GODOT_BIN (see CLAUDE.md > Setup) or add godot to PATH." >&2
  return 1
}

GODOT="$(resolve_godot)"
exec "$GODOT" "$@"
