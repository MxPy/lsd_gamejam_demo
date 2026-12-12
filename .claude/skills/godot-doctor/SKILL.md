---
name: godot-doctor
description: Diagnose the agentic Godot setup (Godot binary, uv version, godot-ai plugin and MCP connection, telemetry). Use when a godot MCP tool is missing or fails, the editor is not connected, or on first setup on a new machine.
allowed-tools: Bash(bash scripts/godot-doctor.sh), mcp__godot-ai__editor_state
---

# Godot setup doctor

1. Run `bash scripts/godot-doctor.sh` and read every `FAIL` / `WARN` line.
2. If the `godot-ai` MCP tools exist, call `editor_state`. A successful reply (editor version, project name, readiness) proves the whole chain works. If the tool is missing or errors, the cause is almost always one of the rows below.
3. Fix in this order, re-running the script after each fix. Only the user can do the editor-side steps — tell them exactly what to click.

| Symptom | Cause | Fix |
|---|---|---|
| `uvx x.y.z is older than 0.9.25` | `godot-ai` passes `--exclude-newer-package`, rejected by old uv; the server exits with code 2 before MCP starts | user runs `uv self update`, then restarts Claude Code |
| `plugin NOT enabled` | addon present but not enabled | Editor: Project → Project Settings → Plugins → **Godot AI** |
| `Godot binary not found` | `GODOT_BIN` unset | add `{"env":{"GODOT_BIN":"<path to *_console.exe>"}}` to `.claude/settings.local.json` |
| `.mcp.json pin does not match addon` | plugin was updated via the dock | set `--from godot-ai==<plugin.cfg version>` and `--exclude-newer <plugin.cfg dependency_cutoff>` in `.mcp.json` |
| tools exist but calls time out / "no editor" | editor closed, wrong project open, or two editors | open this project in Godot 4.7; with several editors use `session_activate` |
| port 8000/9500 busy | another godot-ai instance or other software | change the ports in `.mcp.json` **and** the dock settings together |
| server not reported telemetry-off | dock setting still on | dock → Clients & Settings → Settings → uncheck Telemetry → Apply & Restart Server |
| MCP server shows "needs approval" | first use of a project-scoped server | user approves it in Claude Code (`/mcp`) |

Do not "fix" anything by pressing **Configure** in the dock or by editing `~/.claude.json`.

Report: a short list of what passed, what failed, and the one next action for the user.
