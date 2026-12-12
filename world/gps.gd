extends RefCounted
## Nawigacja: losowy cel na drodze, trasa do niego i dojazd. Vector2 to (x, z) świata.

const RoadMap := preload("res://world/road_map.gd")

const ARRIVAL_RADIUS := 12.0
## Najkrótsza trasa do nowego celu (m).
const MIN_ROUTE := 300.0
## Tyle trwa komunikat o dojechaniu, zanim wylosuje się nowy cel (s).
const ARRIVAL_PAUSE := 3.0
## Co ile przeliczać trasę (s).
const REFRESH := 0.25

var destination := Vector2.ZERO
var route := PackedVector2Array()
## Długość trasy w metrach.
var distance: float = 0.0
var arrived: bool = false

var _has_destination: bool = false
var _pause: float = 0.0
var _refresh: float = 0.0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	_rng.randomize()

func update(car_position: Vector2, delta: float) -> void:
	if arrived:
		_pause -= delta
		if _pause > 0.0:
			return
		arrived = false
		_has_destination = false
	if not _has_destination:
		_pick_destination(car_position)
	elif car_position.distance_to(destination) <= ARRIVAL_RADIUS:
		arrived = true
		_pause = ARRIVAL_PAUSE
		route = PackedVector2Array()
		distance = 0.0
		return
	_refresh -= delta
	if _refresh <= 0.0:
		_refresh = REFRESH
		route = RoadMap.route(car_position, destination)
		distance = RoadMap.length(route)

func _pick_destination(car_position: Vector2) -> void:
	while true:
		var axis: float = RoadMap.LINES[_rng.randi_range(0, RoadMap.LINES.size() - 1)]
		var along := _rng.randf_range(RoadMap.LINES[0], RoadMap.LINES[-1])
		destination = Vector2(axis, along) if _rng.randi_range(0, 1) == 0 else Vector2(along, axis)
		if RoadMap.length(RoadMap.route(car_position, destination)) >= MIN_ROUTE:
			break
	_has_destination = true
	_refresh = 0.0
