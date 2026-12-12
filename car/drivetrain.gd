@tool
extends RefCounted
## Napęd i skręt: nowa prędkość po kroku fizyki i tempo obrotu auta.
## Prędkość w m/s ze znakiem (+ do przodu). Biegi: -1 = R, 0 = N, 1..5.

const Gearbox := preload("res://car/gearbox.gd")

## m/s²
const _BRAKE_DECELERATION := 12.0
const _OVERSPEED_DECELERATION := 6.0
const _ENGINE_BRAKING := 2.0
const _COASTING := 1.0
## Zapas (m/s) na zaokrąglenia: prędkość wraca z Vector3 (float32).
const _OVERSPEED_TOLERANCE := 0.01
## Obroty (tylko do wskazań).
const _IDLE_RPM := 900.0
const _TOP_SPEED_RPM := 6500.0
const _MAX_RPM := 8000.0
const _FREE_REV_RPM := 5000.0
## Opór tarcia o przeszkodę (1/s) przy kontakcie czołowym.
const _CONTACT_DRAG := 1.5

## Promień skrętu w metrach: _TURN_RADIUS + _TURN_RADIUS_GROWTH * prędkość².
const _TURN_RADIUS := 5.0
const _TURN_RADIUS_GROWTH := 0.08

static func step(speed: float, gear: int, throttle: bool, brake: bool, clutch: bool, delta: float) -> float:
	if brake:
		return move_toward(speed, 0.0, _BRAKE_DECELERATION * delta)
	var in_drive: bool = gear != Gearbox.NEUTRAL and not clutch
	if in_drive:
		var top: float = Gearbox.top_speed(gear)
		if absf(speed) > top + _OVERSPEED_TOLERANCE:
			return move_toward(speed, signf(speed) * top, _OVERSPEED_DECELERATION * delta)
		if throttle:
			var target: float = Gearbox.direction(gear) * top
			return move_toward(speed, target, Gearbox.acceleration_at(gear, speed) * delta)
	return move_toward(speed, 0.0, (_ENGINE_BRAKING if in_drive else _COASTING) * delta)

## Docelowe obroty silnika: z biegiem wynikają z prędkości, bez napędu z samego gazu.
static func engine_rpm(speed: float, gear: int, throttle: bool, clutch: bool) -> float:
	if gear == Gearbox.NEUTRAL or clutch:
		return _FREE_REV_RPM if throttle else _IDLE_RPM
	return clampf(_TOP_SPEED_RPM * absf(speed) / Gearbox.top_speed(gear), _IDLE_RPM, _MAX_RPM)

## Obrót w rad/s dla rotate_y; steer w [-1, 1], +1 = w prawo.
static func yaw_rate(speed: float, steer: float) -> float:
	return -steer * speed / (_TURN_RADIUS + _TURN_RADIUS_GROWTH * speed * speed)

## Prędkość po kroku z kontaktem z przeszkodą: nie większa niż faktyczna, pomniejszona o opór.
## into = |przód · normalna przeszkody|: 1 = czołowo, 0 = wzdłuż niej. Znak (kierunek) zostaje.
static func speed_after_contact(speed: float, actual_speed: float, into: float, delta: float) -> float:
	var limited: float = signf(speed) * minf(absf(speed), actual_speed)
	return move_toward(limited, 0.0, _CONTACT_DRAG * into * absf(limited) * delta)
