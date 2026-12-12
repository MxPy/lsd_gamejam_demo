---
name: godot-verify
description: Verify a Godot change actually works - parse check, run the game, read logs, take a screenshot, drive input. Use after every gameplay, scene or script change, and whenever the user reports a bug, a crash or "it doesn't work".
---

# Verify a Godot change

Never claim a change works from reading the code. Run it. Steps 1-2 are cheap and always apply; stop at the first step that shows a problem, fix it, and restart from step 1.

## 1. Parse check (no editor needed)
`bash scripts/godot-check.sh <changed .gd files>` (no args = whole project). Catches syntax errors, type mismatches, unknown identifiers. The PostToolUse hook already does this per edit when `GODOT_BIN` is set.
False positive to know: a `class_name` or autoload added this session may be reported unknown until the editor refreshed `.godot/global_script_class_cache.cfg` — confirm with step 2 instead of "fixing" valid code.

## 2. Editor view (MCP)
1. `editor_state` — confirm the editor is connected, ready, and not already playing.
2. `logs_read` with `source="editor"` — parse errors, script reload warnings, `@tool` errors, `push_error`. Fix all errors; read warnings.

## 3. Run it
1. `project_run` — `mode="main"` (default), `"current"` (open scene) or `"custom"` with `scene="res://...tscn"`. It saves in-memory MCP edits first unless `autosave=false`. It is idempotent: if the game is already running it does **not** switch scenes — call `project_manage` op `stop` first. Read `game_status` / `helper_live` / `recent_errors` in the response.
2. `logs_read` with `source="game"` — runtime errors, `push_error`, failed `assert`, missing-node errors (`Node not found`, `Invalid access to property`), null instances. **Boot-time parse/load errors never appear here** (they fire before the game logger attaches): if the response carries `editor_errors_hint`, or the game did not become live, read `source="editor"`.
3. `editor_screenshot` with `source="game"` and look at the image: is the thing visible, correctly placed, not black/blank, UI not overlapping?
4. Exercise the feature: `game_manage` ops `get_scene_tree`, `get_node_info`, `get_ui_elements` to inspect the live tree; `input_action` / `input_key` / `input_sequence` / `type_text` to play it. Take another screenshot after the input and compare.
5. Stop the game with `project_manage` op `stop` before editing scenes again.

## 4. Report
State what you ran, what the logs said (quote the exact error text), and what you saw. If you could not run the game (editor closed, MCP down), say so plainly instead of implying it was tested — and run `/godot-doctor`.

## Common errors -> usual cause
| Log text | Look at |
|---|---|
| `Invalid access to property or key 'x' on a base object of type 'Nil'` / `on null instance` | `@onready` path wrong, node renamed, scene not instanced yet, freed node |
| `Node not found: "X"` | `get_node`/`$X` path vs real tree (`scene_get_hierarchy`); prefer `%UniqueName` |
| `Signal 'x' is already connected` / `Method not found` on connect | duplicate `connect`, typo, wrong target |
| `Cannot call method 'x' on a null value` right after `instantiate()` | used the node before `add_child` / before `_ready` |
| `Identifier "X" not declared` | missing `class_name`, autoload not registered, typo |
| Black screen, no errors | no `Camera2D/3D` current, node outside viewport, `visible=false`, z-index / layer |
| Physics object falls through / not colliding | collision layer/mask mismatch, missing `CollisionShape` resource, scale on collider |
