#!/usr/bin/env bash
# Claude Code PostToolUse hook: parse-check a .gd file right after the agent edits it.
# Reads the hook JSON on stdin. Exit 2 + stderr = feedback shown to the agent; exit 0 = silent.
# Never blocks on missing tooling: if Godot is not configured the hook does nothing.
set -uo pipefail

input="$(cat)"
# Extract tool_input.file_path without jq; normalise Windows "\\" separators.
path="$(sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' <<<"$input" | head -1)"
path="${path//\\\\/\/}"

[[ "$path" == *.gd ]] || exit 0
[[ "$path" == *"/addons/"* || "$path" == *"/.godot/"* ]] && exit 0
[[ -f "$path" ]] || exit 0

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
out="$(bash "$ROOT/scripts/godot-check.sh" "$path" 2>&1)"
rc=$?

case $rc in
  0) exit 0 ;;
  2) exit 0 ;;   # Godot not configured: stay silent rather than nag on every edit
  *) printf 'GDScript parse check failed after your edit:\n%s\n' "$out" >&2; exit 2 ;;
esac
