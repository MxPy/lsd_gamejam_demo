---
name: godot-gdscript
description: GDScript 4.x conventions for this project - static typing, naming, signals, node references, input, physics, async. Use whenever writing or reviewing .gd files.
---

# GDScript conventions (Godot 4.7)

Indentation is **tabs**. Files, folders, functions, variables: `snake_case`. `class_name` and nodes: `PascalCase`. Constants and enum values: `UPPER_SNAKE`. Private members: leading `_`. Signals: past tense (`health_changed`, `died`).

## Static typing — always
```gdscript
class_name Player
extends CharacterBody2D

signal health_changed(new_health: int)
signal died

@export_range(0.0, 600.0, 1.0) var speed: float = 220.0
@export var max_health: int = 3

@onready var _sprite: Sprite2D = %Sprite
@onready var _hurtbox: Area2D = %Hurtbox

var _health: int = max_health

func _ready() -> void:
	_hurtbox.area_entered.connect(_on_hurtbox_area_entered)

func _physics_process(delta: float) -> void:
	var dir: Vector2 = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	velocity = dir * speed
	move_and_slide()

func take_damage(amount: int) -> void:
	_health = maxi(_health - amount, 0)
	health_changed.emit(_health)
	if _health == 0:
		died.emit()

func _on_hurtbox_area_entered(area: Area2D) -> void:
	pass
```
- Type every variable, parameter and return (`-> void`). Typed collections: `Array[Enemy]`, `Dictionary[String, int]`.
- `:=` only when the right side has a clear static type (`var n := 5`); never from an untyped `get_node(...)`/`load()` result — annotate instead.
- Use `@export` for tunables, `@onready` for node refs. Put `@export` vars first, then `@onready`, then plain vars; lifecycle callbacks (`_ready`, `_process`, `_physics_process`, `_input`) before custom methods.

## Structure
- **Call down, signal up.** Children `emit`; parents `connect`. Connect with callables: `button.pressed.connect(_on_pressed)` — never string-based `connect("sig", ...)`.
- Reference nodes with scene-unique names (`%Name`) or exported `NodePath`/typed `@export var target: Node2D`. Avoid `get_parent()` chains and absolute paths.
- Globals: at most a few autoloads (e.g. an `Events` signal bus, `Game` state). Do not use an autoload where a passed-in reference works.
- Shared data in custom `Resource` classes (`class_name EnemyStats extends Resource` + `@export` fields), not in dictionaries or magic numbers.
- `preload("res://...")` for constants known at parse time; `load()` only for runtime-chosen paths. Instance scenes via a typed `const EnemyScene: PackedScene = preload(...)`.

## Frame logic
- Movement/physics in `_physics_process(delta)`; visuals/UI in `_process(delta)`. Always scale by `delta` where applicable.
- `CharacterBody2D/3D`: set `velocity` then call `move_and_slide()` (no arguments in Godot 4).
- Input via **Input Map actions** (`Input.get_vector`, `Input.is_action_pressed`, `event.is_action_pressed(&"jump")`), never raw keycodes. Define actions with the `input_map_manage` MCP tool.
- Use `&"name"` (StringName) for action/group/animation names in hot paths.

## Async
```gdscript
await get_tree().create_timer(0.5).timeout     # delay
await animation_player.animation_finished      # wait for a signal
```
Code after `await` runs later: the node may have been freed — check `is_instance_valid(self)` if the awaited thing is long. Prefer `Tween` (`create_tween()`) for property animation; `Timer` nodes for repeating events.

## Pitfalls
- `@onready` vars are `null` in `_init` and in `_ready` of a node used before it is in the tree.
- Don't `queue_free()` then keep using the node the same frame; null the reference.
- Modifying a collection while iterating it — iterate a `.duplicate()`.
- Division of two ints is integer division; use `float()` or `/ 2.0`.
- Signals with typed args: handler signature must match arity.
- Don't name a `class_name` the same as an autoload or a built-in class.
- `.uid` files belong in git next to their script. Don't create or delete them by hand.
- `assert()` is stripped in release builds — not for gameplay logic.
- Prefer `push_error()` / `push_warning()` over `print()` for problems so `logs_read` surfaces them.

## After writing
Run `bash scripts/godot-check.sh <file>`, then the `godot-verify` loop.
