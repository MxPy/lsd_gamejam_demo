@tool
extends RefCounted
## Siatka ulic jako dane: osie dróg i najkrótsza trasa. Vector2 to (x, z) świata.

## Osie dróg: te same wartości na x i na z, równy odstęp.
const LINES: Array[float] = [-240.0, -120.0, 0.0, 120.0, 240.0]
const ROAD_WIDTH := 10.0
## Połowa boku terenu.
const HALF_SIZE := 300.0

const _COUNT := 5
const _START_ID := _COUNT * _COUNT
const _GOAL_ID := _START_ID + 1

## Najbliższy punkt na osi którejś drogi.
static func nearest_road_point(point: Vector2) -> Vector2:
	var low := LINES[0]
	var high := LINES[_COUNT - 1]
	var best := Vector2.ZERO
	var best_distance := INF
	for line: float in LINES:
		for candidate: Vector2 in [
			Vector2(line, clampf(point.y, low, high)),
			Vector2(clampf(point.x, low, high), line),
		]:
			var distance := point.distance_to(candidate)
			if distance < best_distance:
				best_distance = distance
				best = candidate
	return best

static func distance_to_road(point: Vector2) -> float:
	return point.distance_to(nearest_road_point(point))

## Najkrótsza droga po ulicach między punktami dróg najbliższymi from i to.
static func route(from: Vector2, to: Vector2) -> PackedVector2Array:
	var graph := AStar2D.new()
	for column: int in _COUNT:
		for row: int in _COUNT:
			var id := column * _COUNT + row
			graph.add_point(id, Vector2(LINES[column], LINES[row]))
			if column > 0:
				graph.connect_points(id, id - _COUNT)
			if row > 0:
				graph.connect_points(id, id - 1)
	var start := nearest_road_point(from)
	var goal := nearest_road_point(to)
	var start_ends := _segment_ends(start)
	var goal_ends := _segment_ends(goal)
	graph.add_point(_START_ID, start)
	graph.add_point(_GOAL_ID, goal)
	for id: int in start_ends:
		graph.connect_points(_START_ID, id)
	for id: int in goal_ends:
		graph.connect_points(_GOAL_ID, id)
	# ten sam odcinek: prosto, bez objazdu przez skrzyżowanie
	if start_ends == goal_ends:
		graph.connect_points(_START_ID, _GOAL_ID)
	return graph.get_point_path(_START_ID, _GOAL_ID)

static func length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i: int in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total

## Numery skrzyżowań na końcach odcinka, na którym leży punkt drogi (na skrzyżowaniu: dwa te same).
static func _segment_ends(point: Vector2) -> Array[int]:
	var column := LINES.find(point.x)
	if column >= 0:
		return [column * _COUNT + _index_below(point.y), column * _COUNT + _index_above(point.y)]
	var row := LINES.find(point.y)
	return [_index_below(point.x) * _COUNT + row, _index_above(point.x) * _COUNT + row]

static func _index_below(value: float) -> int:
	for i: int in range(_COUNT - 1, -1, -1):
		if LINES[i] <= value:
			return i
	return 0

static func _index_above(value: float) -> int:
	for i: int in _COUNT:
		if LINES[i] >= value:
			return i
	return _COUNT - 1
