@tool
extends RefCounted
## Skrzynia biegów: parametry biegów i to, czy bieg może wejść.
## Prędkość w m/s ze znakiem (+ do przodu). Biegi: -1 = R, 0 = N, 1..5.

const NEUTRAL := 0
const REVERSE := -1
const DRIVE_GEARS: Array[int] = [1, 2, 3, 4, 5, -1]

const _KMH_PER_MS := 3.6
## Powyżej tej prędkości w przeciwną stronę bieg nie wchodzi.
const _MAX_OPPOSITE_KMH := 2.0
## Mnożnik przyspieszenia poniżej progu pełnej mocy.
const _LOW_SPEED_FACTOR := 0.25

## m/s²
const _ACCELERATION: Dictionary[int, float] = {1: 6.0, 2: 4.5, 3: 3.5, 4: 2.5, 5: 1.8, REVERSE: 4.0}
const _TOP_SPEED_KMH: Dictionary[int, float] = {1: 20.0, 2: 40.0, 3: 60.0, 4: 90.0, 5: 120.0, REVERSE: 20.0}
const _FULL_POWER_FROM_KMH: Dictionary[int, float] = {1: 0.0, 2: 10.0, 3: 25.0, 4: 40.0, 5: 60.0, REVERSE: 0.0}

## 1 = do przodu, -1 = do tyłu, 0 = luz.
static func direction(gear: int) -> int:
	return signi(gear)

## Prędkość maksymalna biegu w m/s (bez znaku), na luzie 0.
static func top_speed(gear: int) -> float:
	return _TOP_SPEED_KMH.get(gear, 0.0) / _KMH_PER_MS

## Przyspieszenie w m/s² (bez znaku) przy danej prędkości.
static func acceleration_at(gear: int, speed: float) -> float:
	var full: float = _ACCELERATION.get(gear, 0.0)
	var threshold: float = _FULL_POWER_FROM_KMH.get(gear, 0.0) / _KMH_PER_MS
	if absf(speed) < threshold:
		return full * _LOW_SPEED_FACTOR
	return full

static func can_engage(gear: int, speed: float) -> bool:
	return direction(gear) * speed >= -_MAX_OPPOSITE_KMH / _KMH_PER_MS

static func label(gear: int) -> String:
	match gear:
		REVERSE:
			return "R"
		NEUTRAL:
			return "N"
		_:
			return str(gear)
