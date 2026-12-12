#!/usr/bin/env bash
# Headless GDScript parse check. Needs no running editor and no MCP.
#
# Usage:
#   scripts/godot-check.sh                 # every .gd in the project (skips addons/ and .godot/)
#   scripts/godot-check.sh path/a.gd ...   # only the given files (res:// or project-relative)
#
# Exit code: 0 = all parsed, 1 = at least one file has errors, 2 = Godot not found.
#
# This is a *parse* check (syntax, typing, unknown identifiers). It does not run the game and
# cannot see runtime errors - use the MCP `project_run` + `logs_read` loop for those.
# Known limit: a script that references an autoload or class_name which is not yet in
# .godot/global_script_class_cache.cfg can be flagged falsely. Open the project once in the
# editor (or run `scripts/godot.sh --headless --import`, editor closed) to refresh the cache.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

GODOT_SH="$ROOT/scripts/godot.sh"
if ! bash "$GODOT_SH" --version >/dev/null 2>&1; then
  bash "$GODOT_SH" --version 2>&1 | head -3 >&2
  exit 2
fi

files=()
if [[ $# -gt 0 ]]; then
  for f in "$@"; do
    f="${f#res://}"
    # Windows-style input (C:\proj\a.gd or C:/proj/a.gd) -> POSIX path git-bash understands.
    if [[ "$f" =~ ^[A-Za-z]:[\\/] ]] && command -v cygpath >/dev/null 2>&1; then f="$(cygpath -u "$f")"; fi
    f="${f#./}"
    # Absolute path inside the project -> project-relative.
    f="${f#"$ROOT"/}"
    if [[ "$f" == /* || "$f" =~ ^[A-Za-z]:[\\/] ]]; then echo "SKIP (outside project): $f"; continue; fi
    files+=("$f")
  done
else
  while IFS= read -r -d '' f; do files+=("${f#./}"); done < <(
    find . \( -path ./addons -o -path ./.godot -o -path ./.git -o -path ./build \) -prune -o \
      -type f -name '*.gd' -print0
  )
fi

if [[ ${#files[@]} -eq 0 ]]; then
  echo "No .gd files to check."
  exit 0
fi

failed=0
for f in "${files[@]}"; do
  [[ "$f" == *.gd ]] || continue
  if [[ ! -f "$f" ]]; then echo "SKIP (missing): $f"; continue; fi
  out="$(bash "$GODOT_SH" --headless --path "$ROOT" --check-only --script "res://$f" 2>&1)"
  rc=$?
  # Godot may print engine banner lines; keep only the diagnostic lines when failing.
  if [[ $rc -ne 0 ]] || grep -qE "^(SCRIPT ERROR|ERROR|Parse Error)" <<<"$out"; then
    echo "FAIL: $f"
    grep -vE "^(Godot Engine|$)" <<<"$out" | sed 's/^/  /'
    failed=1
  else
    echo "ok:   $f"
  fi
done

exit $failed
