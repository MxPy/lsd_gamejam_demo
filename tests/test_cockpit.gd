@tool
extends McpTestSuite

const CockpitScene: PackedScene = preload("res://ui/cockpit.tscn")

func suite_name() -> String:
	return "cockpit"

func test_layout_on_wider_and_taller_windows() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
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

## Kokpit w drzewie i lista biegów zgłoszonych przez niego.
func _cockpit(picked: Array[int]) -> Control:
	var cockpit: Control = track(CockpitScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(cockpit)
	cockpit.gear_selected.connect(func(gear: int) -> void: picked.append(gear))
	return cockpit

func test_steering_wheel_turns_around_its_center() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var cockpit := _cockpit([])
	var wheel: Control = cockpit.get_node("%SteeringWheel")
	var center: Vector2 = wheel.get_global_transform() * (wheel.size / 2.0)
	for steer: float in [1.0, -1.0]:
		cockpit.show_state(0.0, 0, false, steer, false, false)
		var turned: Vector2 = wheel.get_global_transform() * (wheel.size / 2.0)
		assert_true(turned.distance_to(center) < 1.0, "środek kierownicy uciekł na %s" % turned)
		assert_true(is_equal_approx(wheel.rotation, steer * PI / 2.0), "zły obrót %f" % wheel.rotation)

func test_idle_lever_follows_car_gear() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var picked: Array[int] = []
	var cockpit := _cockpit(picked)
	var lever: Control = cockpit.get_node("%GearLever")
	# na N gałka zostaje w kolumnie ostatniego biegu
	for case: Array in [[3, Vector2(1, -1)], [0, Vector2(1, 0)], [5, Vector2(2, -1)], [-1, Vector2(2, 1)], [0, Vector2(2, 0)], [2, Vector2(0, 1)]]:
		cockpit.show_state(0.0, case[0], false, 0.0, false, false)
		assert_eq(lever.knob, case[1], "bieg %d" % case[0])
	assert_true(picked.is_empty(), "synchronizacja nie może zgłaszać biegu")

func test_dragging_out_of_synced_gear_reports_neutral() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var picked: Array[int] = []
	var cockpit := _cockpit(picked)
	var lever: Control = cockpit.get_node("%GearLever")
	cockpit.show_state(0.0, 3, true, 0.0, false, false)
	assert_true(lever.begin_drag(lever.grid_to_pixels(Vector2(1, -1))), "nie złapał gałki na 3")
	lever.drag_to(lever.grid_to_pixels(Vector2(1, 0)))
	lever.end_drag()
	var expected: Array[int] = [0]
	assert_eq(picked, expected)

func test_sync_leaves_dragged_knob_and_release_snap_alone() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var picked: Array[int] = []
	var cockpit := _cockpit(picked)
	var lever: Control = cockpit.get_node("%GearLever")
	cockpit.show_state(0.0, 0, true, 0.0, false, false)
	lever.begin_drag(lever.grid_to_pixels(lever.knob))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, 0)))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, -0.7)))
	var mid_channel: Vector2 = lever.knob
	cockpit.show_state(0.0, 0, true, 0.0, false, false)
	assert_eq(lever.knob, mid_channel, "synchronizacja ruszyła przeciąganą gałkę")
	# w klatce puszczenia sprzęgła auto ma jeszcze stary bieg, przeskok gałki wygrywa
	cockpit.show_state(0.0, 0, false, 0.0, false, false)
	assert_eq(lever.knob, Vector2(0, -1))
	var expected: Array[int] = [1]
	assert_eq(picked, expected)

func test_show_state_updates_labels() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var cockpit: Control = track(CockpitScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(cockpit)
	cockpit.show_state(42.4, -1, true, 0.0, false, false)
	assert_eq(cockpit.get_node("%SpeedLabel").text, "42 km/h")
	assert_eq(cockpit.get_node("%GearLabel").text, "R")
	assert_true(cockpit.get_node("%ClutchLabel").visible)
