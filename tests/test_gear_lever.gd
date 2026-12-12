@tool
extends McpTestSuite

const LeverScene: PackedScene = preload("res://ui/gear_lever.tscn")

func suite_name() -> String:
	return "gear_lever"

func _lever() -> Control:
	var lever: Control = track(LeverScene.instantiate())
	(Engine.get_main_loop() as SceneTree).root.add_child(lever)
	lever.size = Vector2(220, 200)
	return lever

func test_locked_without_clutch() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var lever := _lever()
	assert_false(lever.begin_drag(lever.grid_to_pixels(lever.knob)))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, -1)))
	assert_eq(lever.knob, Vector2(1, 0))

func test_drag_selects_gear() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var lever := _lever()
	var picked: Array[int] = []
	lever.gear_selected.connect(func(gear: int) -> void: picked.append(gear))
	lever.clutch_pressed = true
	assert_true(lever.begin_drag(lever.grid_to_pixels(lever.knob)))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, 0)))
	lever.drag_to(lever.grid_to_pixels(Vector2(0, -1.5)))
	lever.end_drag()
	assert_eq(picked, [1] as Array[int])

func test_releasing_clutch_ends_drag() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var lever := _lever()
	lever.clutch_pressed = true
	lever.begin_drag(lever.grid_to_pixels(lever.knob))
	lever.drag_to(lever.grid_to_pixels(Vector2(1, -0.4)))
	lever.clutch_pressed = false
	assert_false(lever.dragging)
	assert_eq(lever.knob, Vector2(1, 0))

func test_focus_loss_ends_drag() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var lever := _lever()
	lever.clutch_pressed = true
	lever.begin_drag(lever.grid_to_pixels(lever.knob))
	lever.drag_to(lever.grid_to_pixels(Vector2(1, -0.7)))
	lever.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	assert_false(lever.dragging)
	assert_eq(lever.knob, Vector2(1, -1))

func test_off_centre_grab_does_not_move_knob() -> void:
	if Engine.is_editor_hint():
		skip("wymaga uruchomionej sceny")
		return
	var lever := _lever()
	lever.clutch_pressed = true
	lever.show_gear(1)
	var picked: Array[int] = []
	lever.gear_selected.connect(func(gear: int) -> void: picked.append(gear))
	var grab: Vector2 = lever.grid_to_pixels(lever.knob) + Vector2(0, 20)
	assert_true(lever.begin_drag(grab))
	lever.drag_to(grab)
	assert_eq(lever.knob, Vector2(0, -1))
	assert_true(picked.is_empty(), "bieg zmienił się bez ruchu myszy: %s" % [picked])
