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
## Poniżej tej prędkości tempomat nie działa (km/h).
const _CRUISE_MIN_KMH := 30.0
## Martwa strefa gałki skrętu.
const _STICK_DEADZONE := 0.15

## m/s ze znakiem (+ do przodu).
var speed: float = 0.0
var gear: int = Gearbox.NEUTRAL
var clutch_pressed: bool = false
## Obroty silnika, obr/min.
var rpm: float = 900.0
## [-1, 1], +1 = w prawo.
var steer_input: float = 0.0
var indicators: Indicators = Indicators.new()
## Fałsz, gdy kierowca patrzy w mapę: auto jedzie dalej bez wejść.
var controls_enabled: bool = true
## Prędkość trzymana przez tempomat w m/s; 0 = wyłączony.
var cruise_speed: float = 0.0

func _physics_process(delta: float) -> void:
	clutch_pressed = controls_enabled and Input.is_action_pressed(&"clutch")
	var steer_target: float = _steer_axis() if controls_enabled else 0.0
	steer_input = move_toward(steer_input, steer_target, _STEER_RATE * delta)
	indicators.update_steering(steer_input)
	var throttle: bool = controls_enabled and Input.is_action_pressed(&"throttle")
	var brake: bool = controls_enabled and Input.is_action_pressed(&"brake")
	if brake or clutch_pressed or gear <= Gearbox.NEUTRAL:
		cruise_speed = 0.0
	var holding: bool = cruise_speed > 0.0 and not throttle
	var next: float = Drivetrain.step(
		speed,
		gear,
		throttle or (holding and speed <= cruise_speed),
		brake,
		clutch_pressed,
		delta,
	)
	if holding:
		# nie przestrzelić zadanej ani z dołu, ani wytracając nadmiar po gazie
		next = minf(next, cruise_speed) if speed <= cruise_speed else maxf(next, cruise_speed)
	speed = next
	rpm = move_toward(rpm, Drivetrain.engine_rpm(speed, gear, throttle, clutch_pressed), _RPM_RATE * delta)
	rotate_y(Drivetrain.yaw_rate(speed, steer_input) * delta)
	var forward: Vector3 = -global_basis.z.normalized()
	velocity = forward * speed
	move_and_slide()
	if get_slide_collision_count() > 0:
		speed = Drivetrain.speed_after_contact(speed, get_real_velocity().length(), _hardest_contact(forward), delta)
		# po zderzeniu tempomat nie pcha auta dalej w przeszkodę
		if speed_kmh() < _CRUISE_MIN_KMH:
			cruise_speed = 0.0

## Surowe wychylenie: martwa strefa akcji (0.5) zjadałaby połowę ruchu gałki.
func _steer_axis() -> float:
	var axis: float = Input.get_action_raw_strength(&"steer_right") - Input.get_action_raw_strength(&"steer_left")
	return axis if absf(axis) > _STICK_DEADZONE else 0.0

## Największe |przód · normalna| z kontaktów ostatniego kroku: liczy się najbardziej czołowy, nie pierwszy.
func _hardest_contact(forward: Vector3) -> float:
	var hardest := 0.0
	for i: int in get_slide_collision_count():
		var collision := get_slide_collision(i)
		for j: int in collision.get_collision_count():
			hardest = maxf(hardest, absf(forward.dot(collision.get_normal(j))))
	return hardest

func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event.is_action_pressed(&"cruise"):
		toggle_cruise()
	elif event.is_action_pressed(&"indicator_left"):
		indicators.toggle_left()
	elif event.is_action_pressed(&"indicator_right"):
		indicators.toggle_right()

## Włącza trzymanie obecnej prędkości (bieg do przodu, od 30 km/h) albo je wyłącza.
func toggle_cruise() -> void:
	if cruise_speed > 0.0:
		cruise_speed = 0.0
	elif gear > Gearbox.NEUTRAL and not clutch_pressed and speed * _KMH_PER_MS >= _CRUISE_MIN_KMH:
		cruise_speed = speed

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
