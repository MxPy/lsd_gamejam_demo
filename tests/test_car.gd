@tool
extends McpTestSuite

const CarScene: PackedScene = preload("res://car/car.tscn")

func suite_name() -> String:
	return "car"

func _car() -> CharacterBody3D:
	var car: CharacterBody3D = track(CarScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(car)
	return car

## Długa ściana z licem na z = -10, w poprzek kierunku jazdy auta bez obrotu.
func _wall() -> void:
	var wall: StaticBody3D = track(StaticBody3D.new())
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(400.0, 4.0, 1.0)
	collision.shape = box
	wall.add_child(collision)
	wall.position = Vector3(0.0, 2.0, -10.5)
	(Engine.get_main_loop() as SceneTree).root.add_child(wall)

## Prawdziwe kroki fizyki: runner uruchamia testy w klatce fizyki.
func _drive(car: CharacterBody3D, seconds: float) -> void:
	assert_true(Engine.is_in_physics_frame(), "test wymaga klatki fizyki")
	var delta: float = car.get_physics_process_delta_time()
	for i in roundi(seconds / delta):
		car._physics_process(delta)

## Pełny gaz na jedynce w ścianę; kąt w stopniach od uderzenia czołowego.
func _ram_wall(degrees_from_head_on: float) -> CharacterBody3D:
	var car := _car()
	car.rotation.y = deg_to_rad(degrees_from_head_on)
	car.set_gear(1)
	Input.action_press(&"throttle")
	_drive(car, 6.0)
	return car

func teardown() -> void:
	if Engine.is_editor_hint():
		return # edytor nie ma akcji projektu w InputMap
	Input.action_release(&"throttle")
	Input.action_release(&"clutch")

func test_throttle_in_first_gear_moves_car() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var car := _car()
	car.set_gear(1)
	Input.action_press(&"throttle")
	for i in 10:
		car._physics_process(0.1)
	assert_gt(car.speed_kmh(), 10.0)

func test_clutch_cuts_drive() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var car := _car()
	car.set_gear(1)
	Input.action_press(&"throttle")
	Input.action_press(&"clutch")
	car._physics_process(0.5)
	assert_eq(car.speed, 0.0)

func test_reverse_blocked_while_rolling_forward() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var car := _car()
	assert_true(car.blocked_gears().is_empty())
	car.speed = 10.0
	assert_eq(car.blocked_gears(), [-1] as Array[int])

func test_head_on_wall_hit_stops_and_reverse_gets_out() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_wall()
	var car := _ram_wall(0.0)
	assert_true(absf(car.speed) < 0.1, "nie stanął: %f" % car.speed)
	assert_true(car.position.z > -10.0 and car.position.z < -7.0, "nie stoi przy ścianie: %s" % car.position)
	var stopped_at: float = car.position.z
	car.set_gear(-1)
	_drive(car, 2.0)
	assert_true(car.speed < -4.0, "nie cofa: %f" % car.speed)
	assert_gt(car.position.z, stopped_at + 3.0)

func test_nearly_head_on_wall_hit_stops() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_wall()
	var car := _ram_wall(10.0)
	assert_true(absf(car.speed) < 0.1, "nie stanął: %f" % car.speed)

func test_angled_wall_contact_keeps_moving() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	_wall()
	for case: Vector2 in [Vector2(20.0, 2.0), Vector2(40.0, 4.0), Vector2(60.0, 5.0), Vector2(75.0, 5.0)]:
		var car := _ram_wall(case.x)
		assert_gt(car.speed, case.y, "%d stopni: %f m/s" % [case.x, car.speed])
		assert_true(car.position.x < -10.0, "%d stopni nie sunie wzdłuż ściany: %s" % [case.x, car.position])
		car.free() # kolejny przypadek startuje w tym samym miejscu
		Input.action_release(&"throttle")
