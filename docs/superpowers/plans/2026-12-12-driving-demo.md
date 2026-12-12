# Demo jazdy samochodem — plan implementacji

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Grywalne demo jazdy z pierwszej osoby z ręczną skrzynią (Shift = sprzęgło, lewarek na mysz), na branchu `demo/driving-prototype`.

**Architecture:** Logika (skrzynia, napęd, kierunkowskazy, geometria lewarka) siedzi w małych skryptach bez węzłów, testowanych jednostkowo. `car.tscn` to `CharacterBody3D` z kamerą, kokpit to nakładka 2D, a `main.gd` łączy je sygnałami: auto nie zna interfejsu.

**Tech Stack:** Godot 4.7.2, GDScript, Jolt, runner testów z `addons/godot_ai/testing` (tylko używany, nie zmieniany).

**Spec:** `docs/superpowers/specs/2026-12-12-driving-demo-design.md` — przeczytaj przed zadaniem.

## Global Constraints

- Obowiązują `CLAUDE.md` i skille `godot-gdscript`, `godot-scene`, `godot-test`, `godot-verify`.
- Statyczne typowanie, taby, pliki `snake_case`.
- Zależności między skryptami przez `const X := preload("res://...")`, bez `class_name` (unika fałszywych błędów z cache klas).
- Skrypty czystej logiki mają `@tool`, żeby `test_run` w edytorze mógł je wywoływać.
- Sceny, Input Map i scena główna powstają przez narzędzia MCP `godot-ai`. Nie edytuj ręcznie `.tscn` ani `project.godot`.
- Nie dodawaj wtyczek, zależności ani plików graficznych. Nie dotykaj `addons/`, `.godot/`, `.claude/`.
- Teksty w grze po polsku.
- Testy: `bash scripts/run-tests.sh` (świeży proces, więc bez nieaktualnego cache). Każdy nowy test najpierw ma nie przejść.
- Przed commitem: `bash scripts/godot-check.sh` przechodzi, `filesystem_manage` op `scan` (poprosi użytkownika o zgodę), a `git status` pokazuje plik `.uid` obok każdego nowego `.gd`. `.uid` wchodzą do commita.
- Prędkość w kodzie: m/s ze znakiem (+ do przodu). Biegi: `int`, `-1` = R, `0` = N, `1..5`.

## Review Focus

1. Okno traci fokus w trakcie przeciągania lewarka → przeciąganie się kończy, gałka stoi w legalnej pozycji (Task 3).
2. Strzałki i Q/E wciśnięte razem z Shiftem → działają normalnie (Task 5).
3. Szersze lub wyższe okno → kokpit trzyma dół, lewarek cały na ekranie, horyzont nad deską (Task 6).
4. Gwałtowne szarpnięcie myszą → gałka nigdy nie wychodzi z kanałów H (Task 3).
5. Wjechanie w przeszkodę → licznik spada, da się wrzucić R i wyjechać (Task 2 i Task 6).

---

### Task 1: Runner testów i skrzynia biegów

**Files:**
- Create: `tests/run_headless.gd`, `scripts/run-tests.sh`, `car/gearbox.gd`, `tests/test_gearbox.gd`
- Modify: `CLAUDE.md` (w tabeli narzędzi, przy „Automated tests”, dopisz `scripts/run-tests.sh`)

**Interfaces:**
- Produces:
  - `bash scripts/run-tests.sh` — kod wyjścia 0 tylko gdy wszystkie testy przeszły.
  - `car/gearbox.gd` (`@tool`, `extends RefCounted`, same stałe i funkcje statyczne): `const NEUTRAL := 0`, `const REVERSE := -1`, `const DRIVE_GEARS: Array[int] = [1, 2, 3, 4, 5, -1]`
  - `direction(gear: int) -> int` (1, -1, 0)
  - `top_speed(gear: int) -> float` (m/s, N = 0)
  - `acceleration_at(gear: int, speed: float) -> float` (m/s², z progiem pełnej mocy)
  - `can_engage(gear: int, speed: float) -> bool`
  - `label(gear: int) -> String` ("R", "N", "1".."5")

- [ ] **Step 1: Runner.** `scripts/run-tests.sh` przechodzi do katalogu projektu i robi `exec bash scripts/godot.sh --headless --path . --script res://tests/run_headless.gd`. `tests/run_headless.gd`:

```gdscript
extends SceneTree

func _initialize() -> void:
	process_frame.connect(_run, CONNECT_ONE_SHOT) # root musi być już w drzewie

func _run() -> void:
	var runner := McpTestRunner.new()
	var broken: Array[String] = []
	for file: String in DirAccess.get_files_at("res://tests"):
		if not (file.begins_with("test_") and file.ends_with(".gd")):
			continue
		var script := load("res://tests/" + file) as GDScript
		if script == null or not script.can_instantiate():
			broken.append(file)
			continue
		runner.run_suite(script.new() as McpTestSuite)
	var results: Dictionary = runner.get_results(false)
	print("passed=%d failed=%d skipped=%d" % [results.passed, results.failed, results.skipped])
	for failure: Dictionary in results.failures:
		print("FAIL %s.%s: %s" % [failure.suite, failure.test, failure.message])
	for file: String in broken:
		print("FAIL (nie ładuje się): ", file)
	quit(1 if results.failed > 0 or results.total == 0 or not broken.is_empty() else 0)
```

- [ ] **Step 2: Test `tests/test_gearbox.gd`**

```gdscript
@tool
extends McpTestSuite

const Gearbox := preload("res://car/gearbox.gd")

func suite_name() -> String:
	return "gearbox"

func _near(a: float, b: float, msg: String = "") -> void:
	assert_true(absf(a - b) < 0.001, "%s: %f != %f" % [msg, a, b])

func test_top_speeds() -> void:
	var expected := {1: 20.0, 2: 40.0, 3: 60.0, 4: 90.0, 5: 120.0, -1: 20.0, 0: 0.0}
	for gear: int in expected:
		_near(Gearbox.top_speed(gear) * 3.6, expected[gear], "bieg %d" % gear)

func test_acceleration_and_full_power_threshold() -> void:
	_near(Gearbox.acceleration_at(1, 0.0), 6.0)
	_near(Gearbox.acceleration_at(-1, 0.0), 4.0)
	_near(Gearbox.acceleration_at(2, 9.0 / 3.6), 1.125)
	_near(Gearbox.acceleration_at(5, 0.0), 0.45)
	_near(Gearbox.acceleration_at(5, 60.0 / 3.6), 1.8)
	_near(Gearbox.acceleration_at(0, 0.0), 0.0)

func test_opposite_direction_blocks_engaging() -> void:
	assert_false(Gearbox.can_engage(-1, 2.1 / 3.6))
	assert_true(Gearbox.can_engage(-1, 1.9 / 3.6))
	assert_false(Gearbox.can_engage(1, -2.1 / 3.6))
	assert_true(Gearbox.can_engage(5, -1.9 / 3.6))
	assert_true(Gearbox.can_engage(0, 30.0))
	assert_true(Gearbox.can_engage(-1, -5.0))
	assert_true(Gearbox.can_engage(3, 20.0))

func test_labels() -> void:
	assert_eq(Gearbox.label(-1), "R")
	assert_eq(Gearbox.label(0), "N")
	assert_eq(Gearbox.label(4), "4")
```

- [ ] **Step 3:** `bash scripts/run-tests.sh` → `FAIL (nie ładuje się): test_gearbox.gd`, kod 1.
- [ ] **Step 4:** Zaimplementuj `car/gearbox.gd` z tabelą ze specu (przyspieszenie, maks., pełna moc od; poniżej progu ×0,25; blokada powyżej 2 km/h w przeciwną stronę).
- [ ] **Step 5:** `bash scripts/run-tests.sh` → `failed=0`, kod 0. Uruchom też `test_run` z `suite="gearbox"` → 0 błędów.
- [ ] **Step 6:** Commit: `feat: add headless test runner and gearbox`.

### Task 2: Napęd i skręt

**Files:**
- Create: `car/drivetrain.gd`, `tests/test_drivetrain.gd`

**Interfaces:**
- Consumes: `car/gearbox.gd`.
- Produces (`@tool`, statyczne):
  - `step(speed: float, gear: int, throttle: bool, brake: bool, clutch: bool, delta: float) -> float`
  - `yaw_rate(speed: float, steer: float) -> float` — rad/s do `rotate_y`; `steer` w [-1, 1], +1 = w prawo
  - `speed_along(velocity: Vector3, forward: Vector3) -> float`

- [ ] **Step 1: Test `tests/test_drivetrain.gd`** (nagłówek i `_near` jak w `test_gearbox.gd`, `suite_name()` = `"drivetrain"`, preload `Drivetrain`)

```gdscript
func test_throttle_drives_in_gear_direction() -> void:
	_near(Drivetrain.step(0.0, 1, true, false, false, 0.5), 3.0)
	_near(Drivetrain.step(0.0, -1, true, false, false, 0.5), -2.0)

func test_clutch_and_neutral_coast() -> void:
	_near(Drivetrain.step(10.0, 3, true, false, true, 1.0), 9.0)
	_near(Drivetrain.step(10.0, 0, true, false, false, 1.0), 9.0)

func test_engine_braking_without_throttle() -> void:
	_near(Drivetrain.step(10.0, 3, false, false, false, 1.0), 8.0)

func test_brake_wins_over_throttle_and_never_reverses() -> void:
	_near(Drivetrain.step(20.0, 3, true, true, false, 0.5), 14.0)
	_near(Drivetrain.step(1.0, 0, false, true, false, 1.0), 0.0)
	_near(Drivetrain.step(-1.0, -1, false, true, false, 1.0), 0.0)

func test_top_speed_caps_and_downshift_slows() -> void:
	var speed := 0.0
	for i in 100:
		speed = Drivetrain.step(speed, 1, true, false, false, 0.1)
	_near(speed, 20.0 / 3.6)
	_near(Drivetrain.step(20.0, 1, true, false, false, 1.0), 14.0)

func test_yaw() -> void:
	_near(Drivetrain.yaw_rate(0.0, 1.0), 0.0)
	assert_true(Drivetrain.yaw_rate(5.0, 1.0) < 0.0, "w prawo do przodu")
	assert_true(Drivetrain.yaw_rate(-5.0, 1.0) > 0.0, "cofanie odwraca obrót")
	var slow_radius: float = 5.0 / absf(Drivetrain.yaw_rate(5.0, 1.0))
	var fast_radius: float = 30.0 / absf(Drivetrain.yaw_rate(30.0, 1.0))
	assert_true(fast_radius > slow_radius * 2.0, "szybciej = łagodniej")

func test_speed_after_hitting_obstacle() -> void:
	_near(Drivetrain.speed_along(Vector3(0, 0, -5), Vector3.FORWARD), 5.0)
	_near(Drivetrain.speed_along(Vector3.ZERO, Vector3.FORWARD), 0.0)
	_near(Drivetrain.speed_along(Vector3(3, 0, 0), Vector3.FORWARD), 0.0)
```

- [ ] **Step 2:** `bash scripts/run-tests.sh` → `test_drivetrain.gd` nie przechodzi.
- [ ] **Step 3:** Zaimplementuj. Kolejność w `step`: hamulec (12) → przekroczone maksimum biegu przy puszczonym sprzęgle (6) → gaz przy wrzuconym biegu i puszczonym sprzęgle → wytracanie (2 z napędem, inaczej 1). Wszystko przez `move_toward`. `yaw_rate = -steer * speed / (5.0 + 0.08 * speed * speed)`.
- [ ] **Step 4:** `bash scripts/run-tests.sh` → `failed=0`.
- [ ] **Step 5:** Commit: `feat: add drivetrain physics`.

### Task 3: Lewarek

**Files:**
- Create: `ui/h_pattern.gd`, `ui/gear_lever.gd`, `ui/gear_lever.tscn` (root `Control` `GearLever`, min. 220×200), `tests/test_h_pattern.gd`, `tests/test_gear_lever.gd`

**Interfaces:**
- Consumes: `car/gearbox.gd`.
- Produces:
  - `ui/h_pattern.gd` (`@tool`, statyczne), przestrzeń siatki: x ∈ {0,1,2} to kolumny, y = -1 góra, 0 N, +1 dół:
    - `gear_at(pos: Vector2) -> int` (bieg, gdy `absf(y) >= 0.9` w kolumnie, inaczej 0)
    - `constrain(from: Vector2, target: Vector2, blocked: Array[int]) -> Vector2`
    - `release(pos: Vector2, blocked: Array[int]) -> Vector2`
  - `ui/gear_lever.gd` (`extends Control`): `signal gear_selected(gear: int)` (tylko przy zmianie biegu), `var knob: Vector2 = Vector2(1, 0)`, `var blocked_gears: Array[int]`, `var clutch_pressed: bool`, `var dragging: bool`, `grid_to_pixels(p: Vector2) -> Vector2`, `begin_drag(pixel: Vector2) -> bool`, `drag_to(pixel: Vector2) -> void`, `end_drag() -> void`
  - Układ pikseli: kolumny i rzędy na 20%, 50% i 80% szerokości i wysokości.

- [ ] **Step 1: Test `tests/test_h_pattern.gd`** (`suite_name()` = `"h_pattern"`, preload `HPattern`; `assert_eq` na `Vector2` wystarcza)

```gdscript
func test_gear_positions() -> void:
	var expected := {Vector2(0, -1): 1, Vector2(0, 1): 2, Vector2(1, -1): 3, Vector2(1, 1): 4,
		Vector2(2, -1): 5, Vector2(2, 1): -1, Vector2(1, 0): 0, Vector2(0, -0.5): 0}
	for pos: Vector2 in expected:
		assert_eq(HPattern.gear_at(pos), expected[pos], str(pos))

func test_moves_stay_in_channels() -> void:
	var none: Array[int] = []
	assert_eq(HPattern.constrain(Vector2(1, 0), Vector2(1.6, 0), none), Vector2(1.6, 0))
	assert_eq(HPattern.constrain(Vector2(1, 0), Vector2(1.5, -1), none).y, 0.0)
	assert_eq(HPattern.constrain(Vector2(0, -1), Vector2(0.3, -1), none), Vector2(0, -1))
	assert_eq(HPattern.constrain(Vector2(0, -1), Vector2(0, 1), none), Vector2(0, 1))
	# skos 1 -> 3 nie blokuje gracza
	assert_eq(HPattern.constrain(Vector2(0, -1), Vector2(1, -1), none), Vector2(1, -1))

func test_blocked_gate_does_not_open() -> void:
	var blocked: Array[int] = [-1]
	assert_eq(HPattern.constrain(Vector2(2, 0), Vector2(2, 1), blocked), Vector2(2, 0))

func test_wild_flicks_never_leave_channels() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1
	var none: Array[int] = []
	var pos := Vector2(1, 0)
	for i in 500:
		pos = HPattern.constrain(pos, Vector2(rng.randf_range(-3, 5), rng.randf_range(-3, 3)), none)
		var on_channel: bool = pos.y == 0.0 or is_equal_approx(pos.x, roundf(pos.x))
		var inside: bool = pos.x >= 0.0 and pos.x <= 2.0 and absf(pos.y) <= 1.0
		assert_true(on_channel and inside, "poza kanałem: %s" % pos)

func test_release_snaps() -> void:
	var none: Array[int] = []
	var blocked: Array[int] = [-1]
	assert_eq(HPattern.release(Vector2(0, -0.6), none), Vector2(0, -1))
	assert_eq(HPattern.release(Vector2(0, -0.4), none), Vector2(0, 0))
	assert_eq(HPattern.release(Vector2(0.6, 0), none), Vector2(1, 0))
	assert_eq(HPattern.release(Vector2(2, 0.7), blocked), Vector2(2, 0))
	assert_eq(HPattern.release(Vector2(2, 1), blocked), Vector2(2, 1), "wrzucony bieg nie wypada")
```

- [ ] **Step 2: Test `tests/test_gear_lever.gd`** (`suite_name()` = `"gear_lever"`; każdy test zaczyna od `if Engine.is_editor_hint(): skip("wymaga uruchomionej sceny"); return`)

```gdscript
const LeverScene: PackedScene = preload("res://ui/gear_lever.tscn")

func _lever() -> Control:
	var lever: Control = track(LeverScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(lever)
	lever.size = Vector2(220, 200)
	return lever

# w każdym teście: var lever := _lever(), dalej:

func test_locked_without_clutch() -> void:
	assert_false(lever.begin_drag(lever.grid_to_pixels(lever.knob)))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, -1)))
	assert_eq(lever.knob, Vector2(1, 0))

func test_drag_selects_gear() -> void:
	var picked: Array[int] = []
	lever.gear_selected.connect(func(gear: int) -> void: picked.append(gear))
	lever.clutch_pressed = true
	assert_true(lever.begin_drag(lever.grid_to_pixels(lever.knob)))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, 0)))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, -1.5)))
	lever.end_drag()
	assert_eq(picked, [1] as Array[int])

func test_releasing_clutch_ends_drag() -> void:
	lever.clutch_pressed = true
	lever.begin_drag(lever.grid_to_pixels(lever.knob))
	lever.drag_to(lever.grid_to_pixels(Vector2(1, -0.4)))
	lever.clutch_pressed = false
	assert_false(lever.dragging)
	assert_eq(lever.knob, Vector2(1, 0))

func test_focus_loss_ends_drag() -> void:
	lever.clutch_pressed = true
	lever.begin_drag(lever.grid_to_pixels(lever.knob))
	lever.drag_to(lever.grid_to_pixels(Vector2(1, -0.7)))
	lever.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(lever.dragging)
	assert_eq(lever.knob, Vector2(1, -1))
```

- [ ] **Step 3:** `bash scripts/run-tests.sh` → oba nowe pliki nie przechodzą.
- [ ] **Step 4:** Zaimplementuj `h_pattern.gd`. `constrain`:

```gdscript
var column := roundf(clampf(from.x, 0.0, 2.0))
var wanted := target.clamp(Vector2(0, -1), Vector2(2, 1))
if from.y != 0.0:
	var leaving := absf(wanted.x - column) > 0.5 or signf(wanted.y) != signf(from.y)
	if not leaving:
		return Vector2(column, wanted.y)
var near := roundf(wanted.x)
if absf(wanted.x - near) <= 0.25 and wanted.y != 0.0 and gear_at(Vector2(near, signf(wanted.y))) not in blocked:
	return Vector2(near, wanted.y)
return Vector2(wanted.x, 0.0)
```

`release`: gałka na końcu kanału zostaje; w kanale z `absf(y) >= 0.5` i niezablokowanym biegiem idzie na koniec; inaczej `(roundf(x), 0)`.

- [ ] **Step 5:** `gear_lever.gd`: `_gui_input` (lewy przycisk, ruch) woła `begin_drag`/`drag_to`/`end_drag`; chwyt tylko w promieniu 28 px od gałki; `_draw` rysuje kanały, etykiety 1–5, R, N i gałkę (inny kolor bez sprzęgła). Scenę utwórz przez `scene_manage` i `script_attach`.
- [ ] **Step 6:** `bash scripts/run-tests.sh` → `failed=0`.
- [ ] **Step 7:** Commit: `feat: add H-pattern gear lever`.

### Task 4: Świat

**Files:**
- Create: `world/world.gd`, `world/world.tscn` (root `Node3D` `World` z `DirectionalLight3D` i `WorldEnvironment` z niebem), `tests/test_world.gd`

**Interfaces:**
- Produces: `world.tscn`; `world.gd`: `static func distance_to_road(point: Vector2) -> float` (point = x, z). Przeszkody w grupie `obstacle`, ściany w grupie `wall`. Miejsce startu auta: `(0, 0, 40)`, przodem w -Z.

Geometria budowana w `_ready` z kodu, z `RandomNumberGenerator` o stałym seedzie: teren 400×400 m z kolizją (góra na y = 0); 4 ściany na ±200 m; droga 10 m szerokości, oś to prostokąt x ∈ [-100, 0], z ∈ [-75, 75]; 30 brył i słupków (`StaticBody3D` + mesh + kolizja), oś każdej co najmniej 8 m od osi drogi, część blisko drogi (8–20 m), żeby czuć ruch.

- [ ] **Step 1: Test `tests/test_world.gd`** (`suite_name()` = `"world"`, preload skryptu i sceny)

```gdscript
func test_distance_to_road() -> void:
	assert_eq(World.distance_to_road(Vector2(0, 0)), 0.0)
	assert_eq(World.distance_to_road(Vector2(10, 0)), 10.0)
	assert_eq(World.distance_to_road(Vector2(-50, 0)), 50.0)

func test_layout() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var world: Node = track(WorldScene.instantiate())
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(world)
	var obstacles := tree.get_nodes_in_group(&"obstacle")
	assert_eq(obstacles.size(), 30)
	assert_eq(tree.get_nodes_in_group(&"wall").size(), 4)
	for body: Node3D in obstacles:
		var distance: float = World.distance_to_road(Vector2(body.position.x, body.position.z))
		assert_true(distance >= 8.0, "przeszkoda na drodze: %s" % body.position)
```

`world.gd` nie ma `@tool` (nie buduje sceny w edytorze), więc oba testy zaczynają od skip w edytorze.

- [ ] **Step 2:** `bash scripts/run-tests.sh` → `test_world.gd` nie przechodzi.
- [ ] **Step 3:** Zaimplementuj `world.gd` i zbuduj scenę przez MCP.
- [ ] **Step 4:** `bash scripts/run-tests.sh` → `failed=0`. `logs_read source="editor"` bez błędów.
- [ ] **Step 5:** Commit: `feat: add test world`.

### Task 5: Auto i sterowanie

**Files:**
- Create: `car/indicators.gd`, `car/car.gd`, `car/car.tscn`, `tests/test_indicators.gd`, `tests/test_input.gd`, `tests/test_car.gd`

**Interfaces:**
- Consumes: `Gearbox`, `Drivetrain`.
- Produces:
  - Akcje Input Map: `steer_left` (Left), `steer_right` (Right), `throttle` (Up), `brake` (Down), `clutch` (Shift), `indicator_left` (Q), `indicator_right` (E) — przez `input_map_manage` op `ensure_binding`.
  - `car/indicators.gd` (`@tool`, `extends RefCounted`): `signal changed(left: bool, right: bool)`, `var left: bool`, `var right: bool`, `toggle_left() -> void`, `toggle_right() -> void`
  - `car.gd` (`extends CharacterBody3D`): `var speed: float`, `var gear: int = 0`, `var clutch_pressed: bool`, `var steer_input: float`, `var indicators: Indicators`, `set_gear(value: int) -> void` (bramką jest lewarek), `speed_kmh() -> float` (wartość bezwzględna), `blocked_gears() -> Array[int]`

`car.tscn`: root `CharacterBody3D` `Car`, `motion_mode` = floating, `CollisionShape3D` pudełko 1,8 × 1,0 × 3,8 m na y = 0,6, `Camera3D` na `(-0.35, 1.2, 0.2)`, `current`, poziomo.

`_physics_process`: odczyt wejść; `steer_input` dochodzi do celu z szybkością 4/s; `speed = Drivetrain.step(...)`; `rotate_y(Drivetrain.yaw_rate(speed, steer_input) * delta)`; `velocity = -global_basis.z * speed`; `move_and_slide()`; przy `get_slide_collision_count() > 0` `speed = Drivetrain.speed_along(get_real_velocity(), -global_basis.z)`. Kierunkowskazy w `_unhandled_input`.

- [ ] **Step 1: Testy** (`suite_name()`: `"indicators"`, `"input"`, `"car"`)

```gdscript
# test_indicators.gd
func test_only_one_side_and_toggle_off() -> void:
	var lights: Indicators = Indicators.new()
	lights.toggle_left()
	assert_true(lights.left and not lights.right)
	lights.toggle_right()
	assert_true(lights.right and not lights.left)
	lights.toggle_right()
	assert_false(lights.left or lights.right)

# test_input.gd
func test_actions_work_while_shift_is_held() -> void:
	var keys := {"steer_left": KEY_LEFT, "steer_right": KEY_RIGHT, "throttle": KEY_UP,
		"brake": KEY_DOWN, "indicator_left": KEY_Q, "indicator_right": KEY_E}
	for action: String in keys:
		var event := InputEventKey.new()
		event.keycode = keys[action]
		event.physical_keycode = keys[action]
		event.shift_pressed = true
		event.pressed = true
		var setting: Dictionary = ProjectSettings.get_setting("input/" + action, {"events": []})
		var matched := false
		for bound: InputEvent in setting.events:
			matched = matched or bound.is_match(event, false)
		assert_true(matched, "%s nie działa z Shiftem" % action)
	assert_true(ProjectSettings.has_setting("input/clutch"))

# test_car.gd — każdy test zaczyna od skip w edytorze (jak w test_gear_lever.gd)
func _car() -> CharacterBody3D:
	var car: CharacterBody3D = track(CarScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(car)
	return car

func teardown() -> void:
	if Engine.is_editor_hint():
		return # edytor nie ma akcji projektu w InputMap
	Input.action_release(&"throttle")
	Input.action_release(&"clutch")

# w każdym teście: var car := _car(), dalej:

func test_throttle_in_first_gear_moves_car() -> void:
	car.set_gear(1)
	Input.action_press(&"throttle")
	for i in 10:
		car._physics_process(0.1)
	assert_gt(car.speed_kmh(), 10.0)

func test_clutch_cuts_drive() -> void:
	car.set_gear(1)
	Input.action_press(&"throttle")
	Input.action_press(&"clutch")
	car._physics_process(0.5)
	assert_eq(car.speed, 0.0)

func test_reverse_blocked_while_rolling_forward() -> void:
	assert_true(car.blocked_gears().is_empty())
	car.speed = 10.0
	assert_eq(car.blocked_gears(), [-1] as Array[int])
```

- [ ] **Step 2:** `bash scripts/run-tests.sh` → trzy nowe pliki nie przechodzą.
- [ ] **Step 3:** Dodaj akcje, `indicators.gd`, `car.gd`, scenę.
- [ ] **Step 4:** `bash scripts/run-tests.sh` → `failed=0`.
- [ ] **Step 5:** Commit: `feat: add drivable car and input map`.

### Task 6: Kokpit, scena główna, przejazd

**Files:**
- Create: `ui/steering_wheel.gd`, `ui/cockpit.gd`, `ui/cockpit.tscn`, `main.gd`, `main.tscn`, `tests/test_cockpit.gd`

**Interfaces:**
- Consumes: `car.tscn`, `world.tscn`, `gear_lever.tscn`, `Gearbox.label`.
- Produces (`cockpit.gd`): `signal gear_selected(gear: int)`, `show_state(speed_kmh: float, gear: int, clutch: bool, steer: float, left: bool, right: bool) -> void`, `set_blocked_gears(gears: Array[int]) -> void`

Kokpit: root `Control` `Cockpit` na pełny ekran, `mouse_filter` = ignore. Węzły o unikalnych nazwach: `%Dashboard` (`anchor_top` 0,6 do dołu), `%SteeringWheel` (lewa strona, obrót `steer * 90°`), `%SpeedLabel` ("0 km/h"), `%GearLabel` ("N"), `%ClutchLabel` ("SPRZĘGŁO", widoczny gdy wciśnięte), `%GearLever` (prawy dolny róg, 220×200), `%LeftArrow` i `%RightArrow` (nad deską, migają co 0,4 s).

`main.tscn`: `Node` `Main` z instancjami `World`, `Car` na `(0, 0, 40)` i `CanvasLayer` z `Cockpit`. `main.gd` łączy `gear_selected` z `car.set_gear`, a w `_process` woła `set_blocked_gears` i `show_state`. Ustaw scenę główną przez `project_manage` op `set_main_scene`.

- [ ] **Step 1: Test `tests/test_cockpit.gd`** (`suite_name()` = `"cockpit"`, skip w edytorze)

```gdscript
func test_layout_on_wider_and_taller_windows() -> void:
	for window_size: Vector2 in [Vector2(1152, 648), Vector2(1536, 648), Vector2(1152, 864)]:
		var screen := Control.new()
		(Engine.get_main_loop() as SceneTree).root.add_child(track(screen))
		var cockpit: Control = CockpitScene.instantiate()
		screen.add_child(cockpit)
		screen.size = window_size
		var dashboard: Control = cockpit.get_node("%Dashboard")
		var lever: Control = cockpit.get_node("%GearLever")
		assert_true(absf(dashboard.get_global_rect().end.y - window_size.y) < 1.0, "deska nie trzyma dołu")
		assert_true(dashboard.get_global_rect().position.y > window_size.y * 0.5, "deska zasłania horyzont")
		assert_true(Rect2(Vector2.ZERO, window_size).encloses(lever.get_global_rect()), "lewarek poza ekranem %s" % window_size)

func test_show_state_updates_labels() -> void:
	var cockpit: Control = track(CockpitScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(cockpit)
	cockpit.show_state(42.4, -1, true, 0.0, false, false)
	assert_eq(cockpit.get_node("%SpeedLabel").text, "42 km/h")
	assert_eq(cockpit.get_node("%GearLabel").text, "R")
	assert_true(cockpit.get_node("%ClutchLabel").visible)
```

- [ ] **Step 2:** `bash scripts/run-tests.sh` → `test_cockpit.gd` nie przechodzi.
- [ ] **Step 3:** Zaimplementuj kokpit, `main`, ustaw scenę główną.
- [ ] **Step 4:** `bash scripts/run-tests.sh` → `failed=0`; `test_run` w edytorze → 0 błędów (część testów pominięta).
- [ ] **Step 5: Przejazd w grze** (skill `godot-verify`). `project_run`; `logs_read` `game` i `editor` bez błędów; zrzut ekranu: droga i horyzont nad deską, nic się nie nakłada. Potem przez `game_manage`, odczytując po każdym kroku `get_ui_elements`:
  1. Przytrzymaj Shift (`input_key`), przeciągnij gałkę na 1 (`input_mouse`: button, motion przez N, button) → `%GearLabel` = "1". Puść Shift, przytrzymaj Up → prędkość rośnie, maks. 20 km/h.
  2. Sprzęgło i bieg 3 → prędkość rośnie powyżej 20 km/h.
  3. Down → 0 km/h. Sprzęgło, N, potem R; Up → auto cofa.
  4. Bez Shiftu próba przeciągnięcia → bieg się nie zmienia.
  5. Q, E (także z Shiftem) → miga właściwa strzałka.
  6. Wjedź w bryłę → licznik spada do ~0, R wchodzi i da się wyjechać.
  Na koniec `project_manage` op `stop`. Czego nie dało się zasymulować, zapisz w raporcie jako niesprawdzone.
- [ ] **Step 6:** Commit: `feat: add cockpit and main scene`.
