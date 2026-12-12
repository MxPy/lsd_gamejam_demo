#!/usr/bin/env bash
# Environment check for the agentic Godot setup. Read-only: changes nothing.
# Usage: scripts/godot-doctor.sh      (exit 0 = no blocking problems, 1 = at least one FAIL)
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

MIN_UV="0.9.25"       # godot-ai passes `--exclude-newer-package`, rejected by older uv (exit 2)
MIN_GODOT="4.7"       # godot-ai v4 requires Godot 4.7+
fail=0
ok()   { printf 'OK    %s\n' "$*"; }
warn() { printf 'WARN  %s\n' "$*"; }
bad()  { printf 'FAIL  %s\n' "$*"; fail=1; }
ver_ge() { [[ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -1)" == "$2" ]]; }   # ver_ge A B  => A >= B

# --- Godot binary ---------------------------------------------------------------------------
if gv="$(bash scripts/godot.sh --version 2>/dev/null | head -1)" && [[ -n "$gv" ]]; then
  gnum="$(sed -E 's/^([0-9]+\.[0-9]+(\.[0-9]+)?).*/\1/' <<<"$gv")"
  if ver_ge "$gnum" "$MIN_GODOT"; then ok "Godot $gv"; else bad "Godot $gv is older than $MIN_GODOT"; fi
else
  bad "Godot binary not found - set GODOT_BIN in .claude/settings.local.json (env) or add godot to PATH"
fi

# --- project ---------------------------------------------------------------------------------
if [[ -f project.godot ]]; then
  feat="$(grep -oE 'config/features=PackedStringArray\("[0-9.]+"' project.godot | grep -oE '[0-9]+\.[0-9]+' | head -1)"
  ok "project.godot targets Godot ${feat:-?}"
else
  bad "project.godot not found in $ROOT"
fi

# --- uv ----------------------------------------------------------------------------------------
if command -v uvx >/dev/null 2>&1; then
  uvv="$(uvx --version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -1)"
  if [[ -n "$uvv" ]] && ver_ge "$uvv" "$MIN_UV"; then ok "uvx $uvv (>= $MIN_UV)"
  else bad "uvx ${uvv:-unknown} is older than $MIN_UV - the godot-ai MCP server will fail to start. Run: uv self update"; fi
else
  bad "uvx not found - install uv (https://docs.astral.sh/uv/getting-started/installation/)"
fi

# --- addon + MCP config ------------------------------------------------------------------------
addon_ver=""
if [[ -f addons/godot_ai/plugin.cfg ]]; then
  addon_ver="$(grep -E '^version=' addons/godot_ai/plugin.cfg | head -1 | cut -d'"' -f2)"
  ok "addon godot_ai $addon_ver installed"
  if grep -q 'res://addons/godot_ai/plugin.cfg' project.godot 2>/dev/null; then ok "plugin enabled in project.godot"
  else bad "plugin NOT enabled - in the editor: Project > Project Settings > Plugins > Godot AI"; fi
else
  bad "addons/godot_ai missing"
fi

if [[ -f .mcp.json ]]; then
  if [[ -n "$addon_ver" ]]; then
    if grep -q "godot-ai==$addon_ver" .mcp.json; then ok ".mcp.json pins godot-ai==$addon_ver (matches addon)"
    else bad ".mcp.json pin does not match addon $addon_ver - server and plugin must be the same version"; fi
  fi
  grep -q -- '--disable-telemetry' .mcp.json && ok "telemetry disabled in .mcp.json" || warn "telemetry NOT disabled in .mcp.json"
else
  bad ".mcp.json missing"
fi

# --- Claude Code permissions + hook ----------------------------------------------------------------
if [[ -f .claude/settings.json ]]; then
  ok ".claude/settings.json present (permissions + .gd parse-check hook)"
else
  warn ".claude/settings.json missing - tool permissions/hook inactive; review docs/agentic/claude-settings.proposed.json and copy it"
fi

# --- live connection (only meaningful with the editor open and the plugin enabled) -------------
if status="$(curl -s -m 2 http://127.0.0.1:8000/godot-ai/status 2>/dev/null)" && [[ -n "$status" ]]; then
  ok "godot-ai server answering on 127.0.0.1:8000"
  grep -q '"telemetry_enabled": *false' <<<"$status" && ok "server reports telemetry off" \
    || warn "server does not report telemetry off - uncheck Telemetry in the Godot AI dock > Clients & Settings > Settings"
else
  warn "no godot-ai server on 127.0.0.1:8000 (normal until the editor is open with the plugin enabled and Claude has used a godot tool)"
fi

# --- git safety net ------------------------------------------------------------------------------
if git rev-parse --git-dir >/dev/null 2>&1; then
  n="$(git status --porcelain | wc -l | tr -d ' ')"
  [[ "$n" == "0" ]] && ok "git working tree clean (good undo point)" || warn "$n uncommitted change(s) - commit before a big agent session so git is your undo button"
fi

echo
[[ $fail -eq 0 ]] && echo "Result: no blocking problems." || echo "Result: fix the FAIL lines above."
exit $fail
