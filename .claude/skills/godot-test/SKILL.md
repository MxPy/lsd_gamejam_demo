---
name: godot-test
description: Write and run automated GDScript tests for this Godot project with the godot-ai test runner (McpTestSuite + the test_run tool). Use when adding tests, fixing a regression, or checking game logic without playing it.
---

# Testing with the godot-ai runner

Suites run **inside the editor** (they are `@tool` scripts), against whichever project the connected editor has open. They are good for logic, resources, scene structure and instantiation. For behaviour that needs a running game (input, physics over time), use `godot-verify` with `game_manage`.

## Write a suite
Location: `res://tests/` (any subfolder). File name `test_*.gd`. Must `extends McpTestSuite`, be `@tool`, and return a **unique** `suite_name()`.

```gdscript
@tool
extends McpTestSuite

const PlayerScene: PackedScene = preload("res://player/player.tscn")

func suite_name() -> String:
	return "player"

func test_player_root_is_character_body() -> void:
	var player: Node = track(PlayerScene.instantiate())   # track(): freed automatically after the test
	assert_true(player is CharacterBody2D, "player root should be a CharacterBody2D")

func test_speed_is_positive() -> void:
	var player = track(PlayerScene.instantiate())
	assert_gt(player.speed, 0.0, "speed must be positive")

func test_needs_open_scene() -> void:
	if EditorInterface.get_edited_scene_root() == null:
		skip("no scene open")
		return
```

API (verified in `addons/godot_ai/testing/test_suite.gd`):
- Asserts: `assert_true`, `assert_false`, `assert_eq`, `assert_ne`, `assert_gt`, `assert_has_key`, `assert_contains`, `assert_is_error`. Each takes an optional message as the last argument.
- Lifecycle: `suite_setup(ctx)`, `setup()`, `teardown()`, `suite_teardown()`. `track(obj)` auto-frees. `skip(reason)` / `skip_suite(reason)`.

Rules:
- Every `test_*` method runs, alphabetically. Tests must be **synchronous** — an `await` that actually suspends fails the test.
- Test one behaviour per method; name it after the behaviour.
- Never test by printing; assert.
- A file with a parse error does not run and shows up in `load_errors` of the result — read it.

## Run
- `test_run` — all suites. Filter with its `suite` parameter (exact `suite_name()`); an unknown name is an error listing the available suites. Other filters: `test_name`, `exclude_test_name`, `verbose`.
- `test_manage` op `results_get` — last results again.
- Debug a failure by reading the assertion message, then `logs_read` with `source="editor"`.

## When tests are worth it in a game jam
Add a test when a bug was fixed (regression), for pure logic (score, inventory, state machines, damage math) and for "this scene still instantiates and has the nodes the script expects". Skip tests for feel, art and layout — verify those by running the game.
