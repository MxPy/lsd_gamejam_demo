@tool
extends McpTestSuite

const HPattern := preload("res://ui/h_pattern.gd")

func suite_name() -> String:
	return "h_pattern"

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

func test_sideways_drift_keeps_engaged_gear() -> void:
	var none: Array[int] = []
	assert_eq(HPattern.constrain(Vector2(0, -1), Vector2(0.6, -1), none), Vector2(0, -1))
	assert_eq(HPattern.constrain(Vector2(2, 1), Vector2(1.4, 0.6), none), Vector2(2, 0.6))
	# płytko w kanale gałka nadal łatwo wychodzi na linię N
	assert_eq(HPattern.constrain(Vector2(0, -0.3), Vector2(0.6, -0.3), none).y, 0.0)
