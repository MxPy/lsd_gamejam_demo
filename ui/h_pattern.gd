@tool
extends RefCounted
## Geometria układu H. Przestrzeń siatki: x = 0..2 to kolumny,
## y = -1 góra, 0 linia N, +1 dół. Gałka leży zawsze w kanale.

const Gearbox := preload("res://car/gearbox.gd")

## Biegi na końcach kanałów, od lewej kolumny.
const _TOP_GEARS: Array[int] = [1, 3, 5]
const _BOTTOM_GEARS: Array[int] = [2, 4, Gearbox.REVERSE]

const _LAST_COLUMN := 2
## Od tej wysokości w kanale bieg jest wrzucony.
const _ENGAGED_FROM := 0.9
## Od tej wysokości puszczona gałka przeskakuje do końca kanału.
const _SNAP_FROM := 0.5
## Jak daleko od kolumny cel może leżeć, żeby gałka weszła w kanał.
const _GATE_HALF_WIDTH := 0.25

static func gear_at(pos: Vector2) -> int:
	var column := roundi(pos.x)
	if absf(pos.y) < _ENGAGED_FROM or column < 0 or column > _LAST_COLUMN or not is_equal_approx(pos.x, column):
		return Gearbox.NEUTRAL
	return _TOP_GEARS[column] if pos.y < 0.0 else _BOTTOM_GEARS[column]

## Spoczynkowa pozycja gałki dla biegu; na N zostaje w kolumnie, w której jest from.
static func position_of(gear: int, from: Vector2) -> Vector2:
	var top := _TOP_GEARS.find(gear)
	if top >= 0:
		return Vector2(top, -1)
	var bottom := _BOTTOM_GEARS.find(gear)
	if bottom >= 0:
		return Vector2(bottom, 1)
	return Vector2(roundf(clampf(from.x, 0.0, _LAST_COLUMN)), 0.0)

## Pozycja gałki po ruchu z from (w kanale) w stronę target.
static func constrain(from: Vector2, target: Vector2, blocked: Array[int]) -> Vector2:
	var column := roundf(clampf(from.x, 0.0, _LAST_COLUMN))
	var wanted := target.clamp(Vector2(0, -1), Vector2(_LAST_COLUMN, 1))
	if from.y != 0.0:
		# głęboko w kanale znos w bok nie wytrąca gałki z biegu
		var limit := 0.75 if absf(wanted.y) >= _SNAP_FROM else 0.5
		var leaving := absf(wanted.x - column) > limit or signf(wanted.y) != signf(from.y)
		if not leaving:
			return Vector2(column, wanted.y)
	var near := roundf(wanted.x)
	if absf(wanted.x - near) <= _GATE_HALF_WIDTH and wanted.y != 0.0 and gear_at(Vector2(near, signf(wanted.y))) not in blocked:
		return Vector2(near, wanted.y)
	return Vector2(wanted.x, 0.0)

## Pozycja gałki po puszczeniu: koniec kanału albo linia N.
static func release(pos: Vector2, blocked: Array[int]) -> Vector2:
	var column := roundf(clampf(pos.x, 0.0, _LAST_COLUMN))
	var end := Vector2(column, signf(pos.y))
	# wrzucony bieg nie wypada, nawet gdy jest już zablokowany
	if gear_at(pos) != Gearbox.NEUTRAL or (absf(pos.y) >= _SNAP_FROM and gear_at(end) not in blocked):
		return end
	return Vector2(column, 0.0)
