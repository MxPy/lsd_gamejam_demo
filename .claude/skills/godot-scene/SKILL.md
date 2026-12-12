---
name: godot-scene
description: Build or change Godot scenes, nodes, UI, signals, animations and project settings through the godot-ai MCP tools instead of hand-editing .tscn files. Use when creating levels, characters, UI, or wiring nodes together.
---

# Building scenes with the godot-ai MCP

## Why not edit `.tscn` / `.tres` by hand
The editor keeps open scenes in memory and writes them back on save — a disk edit made behind its back is lost or triggers a reload dialog. Hand-written text also has to keep `uid://` ids and `ext_resource`/`sub_resource` ids consistent. Use MCP tools; fall back to text editing only for something no tool covers, and then only for scenes that are **not open** in the editor.

## Workflow
1. `editor_state` — connected? which scene is open?
2. Create/open: `scene_manage` op `create` (new scene) or `scene_open`. Reuse by composition: `scene_manage` op `instantiate` to nest an existing `.tscn`.
3. Add structure: `node_create` for one node; for several related edits use **`batch_execute`** (atomic, rolls back on the first error — a half-built scene never remains).
4. Configure: `node_set_property`; hierarchy edits with `node_manage` (`reparent`, `move`, `rename`, `duplicate`, `delete`, `add_to_group`).
5. Behaviour: `script_create` -> `script_attach` (GDScript is validated on creation); small edits with `script_patch`. Follow `godot-gdscript`.
6. Wiring: `signal_manage`; UI layout/anchors/containers: `ui_manage`; input actions: `input_map_manage` (never edit the `[input]` section of `project.godot` by hand).
7. Other domains when needed: `animation_create` / `animation_manage`, `material_manage`, `particle_manage`, `camera_manage`, `theme_manage`, `audio_manage`, `tilemap_manage` / `tileset_manage`, `navigation_manage`, `gridmap_manage`, `csg_manage`, `resource_manage`.
8. `scene_save`, then check: `scene_get_hierarchy` (structure) and `editor_screenshot` with `source="viewport"` (3D) or `"viewport_2d"` (2D). Then run it — see `godot-verify`.

Tool parameters differ per tool and op: read the tool's schema before the first call rather than guessing names.

## Design rules (keep scenes simple)
- One scene = one responsibility (`player.tscn`, `enemy.tscn`, `hud.tscn`, `level_01.tscn`); the scene's root node owns the script.
- **Call down, signal up**: parents call methods on children; children emit signals, never reach into parents (`get_parent().get_parent()` is a bug waiting to happen).
- Give nodes a scene-unique name (`%Name`) when scripts reference them; avoid long `$A/B/C` paths.
- Name nodes `PascalCase`; group things that need to be found together (`add_to_group`) instead of searching by name.
- Pick physics bodies deliberately: `CharacterBody2D/3D` for controlled movement, `RigidBody` for simulated, `Area` for triggers. Set collision **layers/masks** on purpose and write down what each layer means in `project.godot` layer names.
- 2D pixel art: set texture filter to *Nearest* once in project settings (`project_manage` op `settings_set`), not per sprite.
- Keep levels data-driven (exported properties / `Resource` files) so tuning needs no code change.

## Don't
- Don't create `.uid` files, `.import` files or anything under `.godot/` yourself.
- Don't rename/move/delete project files with the shell; use `filesystem_manage` so references and UIDs stay valid.
- Don't leave the game running while editing scenes (`project_manage` op `stop`).
