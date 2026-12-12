@tool
extends McpTestSuite

func suite_name() -> String:
	return "input"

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
