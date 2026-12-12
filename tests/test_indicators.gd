@tool
extends McpTestSuite

const Indicators := preload("res://car/indicators.gd")

func suite_name() -> String:
	return "indicators"

func test_only_one_side_and_toggle_off() -> void:
	var lights: Indicators = Indicators.new()
	lights.toggle_left()
	assert_true(lights.left and not lights.right)
	lights.toggle_right()
	assert_true(lights.right and not lights.left)
	lights.toggle_right()
	assert_false(lights.left or lights.right)
