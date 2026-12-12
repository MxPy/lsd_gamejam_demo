@tool
extends McpTestSuite

const CarScene: PackedScene = preload("res://car/car.tscn")

func suite_name() -> String:
	return "car"

func _car() -> CharacterBody3D:
	var car: CharacterBody3D = track(CarScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(car)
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
