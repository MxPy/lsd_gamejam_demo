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
