extends CharacterBody3D
## Auto gracza: wejścia, napęd, skręt, kolizje i kierunkowskazy.
## Nie zna interfejsu: wystawia stan, a scena nadrzędna go czyta i ustawia bieg.

const Drivetrain := preload("res://car/drivetrain.gd")
const Gearbox := preload("res://car/gearbox.gd")
const Indicators := preload("res://car/indicators.gd")

const _KMH_PER_MS := 3.6
## Jak szybko skręt dochodzi do celu (1/s).
const _STEER_RATE := 1.0
## Jak szybko obroty dochodzą do celu (obr/min na sekundę).
const _RPM_RATE := 10000.0

## m/s ze znakiem (+ do przodu).
var speed: float = 0.0
var gear: int = Gearbox.NEUTRAL
var clutch_pressed: bool = false
## Obroty silnika, obr/min.
var rpm: float = 900.0
## [-1, 1], +1 = w prawo.
var steer_input: float = 0.0
var indicators: Indicators = Indicators.new()

func _physics_process(delta: float) -> void:
	clutch_pressed = Input.is_action_pressed(&"clutch")
	var steer_target: float = Input.get_axis(&"steer_left", &"steer_right")
	steer_input = move_toward(steer_input, steer_target, _STEER_RATE * delta)
	var throttle: bool = Input.is_action_pressed(&"throttle")
	speed = Drivetrain.step(
		speed,
		gear,
		throttle,
		Input.is_action_pressed(&"brake"),
		clutch_pressed,
		delta,
	)
	rpm = move_toward(rpm, Drivetrain.engine_rpm(speed, gear, throttle, clutch_pressed), _RPM_RATE * delta)
	rotate_y(Drivetrain.yaw_rate(speed, steer_input) * delta)
	var forward: Vector3 = -global_basis.z.normalized()
	velocity = forward * speed
	move_and_slide()
	if get_slide_collision_count() > 0:
		speed = Drivetrain.speed_after_contact(speed, get_real_velocity().length(), _hardest_contact(forward), delta)

## Największe |przód · normalna| z kontaktów ostatniego kroku: liczy się najbardziej czołowy, nie pierwszy.
func _hardest_contact(forward: Vector3) -> float:
	var hardest := 0.0
	for i: int in get_slide_collision_count():
		var collision := get_slide_collision(i)
		for j: int in collision.get_collision_count():
			hardest = maxf(hardest, absf(forward.dot(collision.get_normal(j))))
	return hardest

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"indicator_left"):
		indicators.toggle_left()
	elif event.is_action_pressed(&"indicator_right"):
		indicators.toggle_right()

## Bez warunków: bramką jest lewarek, który może zgłosić bieg już przy puszczaniu sprzęgła.
func set_gear(value: int) -> void:
	gear = value

## Wartość bezwzględna, do licznika.
func speed_kmh() -> float:
	return absf(speed) * _KMH_PER_MS

## Biegi, które przy obecnej prędkości nie mogą wejść.
func blocked_gears() -> Array[int]:
	var blocked: Array[int] = []
	for candidate: int in Gearbox.DRIVE_GEARS:
		if not Gearbox.can_engage(candidate, speed):
			blocked.append(candidate)
	return blocked
