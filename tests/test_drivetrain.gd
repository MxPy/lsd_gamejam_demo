@tool
extends McpTestSuite

const Drivetrain := preload("res://car/drivetrain.gd")

func suite_name() -> String:
	return "drivetrain"

func _near(a: float, b: float, msg: String = "") -> void:
	assert_true(absf(a - b) < 0.001, "%s: %f != %f" % [msg, a, b])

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

## Auto odczytuje prędkość z Vector3 (float32), więc na maksimum może wyjść o włos więcej.
func test_rounding_above_top_speed_still_engine_brakes() -> void:
	var top := 20.0 / 3.6
	_near(Drivetrain.step(top + 0.000001, 1, false, false, false, 1.0), top - 2.0)
	_near(Drivetrain.step(-top - 0.000001, -1, false, false, false, 1.0), 2.0 - top)

func test_yaw() -> void:
	_near(Drivetrain.yaw_rate(0.0, 1.0), 0.0)
	assert_true(Drivetrain.yaw_rate(5.0, 1.0) < 0.0, "w prawo do przodu")
	assert_true(Drivetrain.yaw_rate(-5.0, 1.0) > 0.0, "cofanie odwraca obrót")
	var slow_radius: float = 5.0 / absf(Drivetrain.yaw_rate(5.0, 1.0))
	var fast_radius: float = 30.0 / absf(Drivetrain.yaw_rate(30.0, 1.0))
	assert_true(fast_radius > slow_radius * 2.0, "szybciej = łagodniej")

func test_head_on_contact_stops() -> void:
	_near(Drivetrain.speed_after_contact(5.0, 0.0, 1.0, 0.1), 0.0)

func test_grazing_contact_keeps_speed() -> void:
	_near(Drivetrain.speed_after_contact(16.0, 16.0, 0.0, 0.1), 16.0)

func test_contact_drag_grows_with_angle_into_obstacle() -> void:
	_near(Drivetrain.speed_after_contact(4.0, 4.0, 0.5, 0.1), 3.7)
	_near(Drivetrain.speed_after_contact(4.0, 4.0, 1.0, 0.1), 3.4)

func test_contact_keeps_reverse_sign() -> void:
	_near(Drivetrain.speed_after_contact(-5.0, 5.0, 0.0, 0.1), -5.0)
	_near(Drivetrain.speed_after_contact(-4.0, 4.0, 0.5, 0.1), -3.7)

func test_contact_never_exceeds_actual_speed() -> void:
	_near(Drivetrain.speed_after_contact(5.0, 2.0, 0.0, 0.1), 2.0)
	_near(Drivetrain.speed_after_contact(-5.0, 2.0, 0.0, 0.1), -2.0)
	_near(Drivetrain.speed_after_contact(2.0, 5.0, 0.0, 0.1), 2.0)
