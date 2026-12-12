extends Node3D
## Świat: teren, niewidzialne ściany, siatka ulic i przeszkody.
## Geometria powstaje przy starcie gry; stały seed daje zawsze ten sam układ.

const RoadMap := preload("res://world/road_map.gd")

## Tuż nad terenem, żeby droga z nim nie migotała.
const ROAD_LIFT := 0.02

## Przerywana linia środkowa: długość kreski, odstęp kreska + przerwa i szerokość.
const DASH_LENGTH := 3.0
const DASH_PERIOD := 6.0
const DASH_WIDTH := 0.2

const WALL_HEIGHT := 5.0
const WALL_THICKNESS := 1.0

## Odsunięcie przeszkody przydrożnej od osi drogi.
const ROADSIDE_MIN := 8.0
const ROADSIDE_MAX := 14.0
## Miejsca przeszkód wzdłuż odcinka (ułamki jego długości) i ich rozrzut w metrach.
const ROADSIDE_SPOTS: Array[float] = [0.3, 0.7]
const ALONG_JITTER := 5.0

## Rozrzut budynku wokół środka kwartału.
const BUILDING_JITTER := 20.0

const SEED := 2026

const GROUND_COLOR := Color(0.28, 0.45, 0.24)
const ROAD_COLOR := Color(0.16, 0.16, 0.18)
const LINE_COLOR := Color(0.9, 0.9, 0.85)
const OBSTACLE_COLORS: Array[Color] = [
	Color(0.85, 0.25, 0.2),
	Color(0.95, 0.7, 0.15),
	Color(0.2, 0.45, 0.8),
	Color(0.9, 0.9, 0.85),
	Color(0.55, 0.3, 0.7),
]

var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = SEED
	_build_ground()
	_build_walls()
	_build_roads()
	_build_centre_line()
	_build_roadside_obstacles()
	_build_buildings()

func _build_ground() -> void:
	var size := RoadMap.HALF_SIZE * 2.0
	var shape := BoxShape3D.new()
	shape.size = Vector3(size, 1.0, size)
	var body := _add_body(shape, Vector3(0.0, -0.5, 0.0))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	# Siatka leży na górnej ścianie bryły kolizji (y = 0).
	_add_mesh(body, mesh, GROUND_COLOR, Vector3(0.0, 0.5, 0.0))

func _build_walls() -> void:
	var along_z := Vector3(WALL_THICKNESS, WALL_HEIGHT, RoadMap.HALF_SIZE * 2.0)
	var along_x := Vector3(RoadMap.HALF_SIZE * 2.0, WALL_HEIGHT, WALL_THICKNESS)
	var y := WALL_HEIGHT / 2.0
	for side: float in [-1.0, 1.0]:
		var west_east := BoxShape3D.new()
		west_east.size = along_z
		_add_body(west_east, Vector3(side * RoadMap.HALF_SIZE, y, 0.0)).add_to_group(&"wall")
		var north_south := BoxShape3D.new()
		north_south.size = along_x
		_add_body(north_south, Vector3(0.0, y, side * RoadMap.HALF_SIZE)).add_to_group(&"wall")

## Drogi wzdłuż X są ciągłe, wzdłuż Z mieszczą się między nimi,
## więc płaszczyzny nie nakładają się na siebie.
func _build_roads() -> void:
	var first: float = RoadMap.LINES[0]
	var last: float = RoadMap.LINES[-1]
	for line: float in RoadMap.LINES:
		_add_road_strip(Vector2(last - first + RoadMap.ROAD_WIDTH, RoadMap.ROAD_WIDTH), Vector2((first + last) / 2.0, line))
		for i: int in range(1, RoadMap.LINES.size()):
			var from: float = RoadMap.LINES[i - 1]
			var to: float = RoadMap.LINES[i]
			_add_road_strip(Vector2(RoadMap.ROAD_WIDTH, to - from - RoadMap.ROAD_WIDTH), Vector2(line, (from + to) / 2.0))

func _add_road_strip(size: Vector2, center: Vector2) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	_add_mesh(self, mesh, ROAD_COLOR, Vector3(center.x, ROAD_LIFT, center.y))

## Sama grafika, bez kolizji: kreski na osiach dróg, żeby było widać ruch.
func _build_centre_line() -> void:
	var line := Node3D.new()
	line.name = "CentreLine"
	add_child(line)
	var material := StandardMaterial3D.new()
	material.albedo_color = LINE_COLOR
	material.roughness = 0.9
	# Jedna siatka na kierunek, wspólna dla wszystkich kresek.
	var along_x := PlaneMesh.new()
	along_x.size = Vector2(DASH_LENGTH, DASH_WIDTH)
	along_x.material = material
	var along_z := PlaneMesh.new()
	along_z.size = Vector2(DASH_WIDTH, DASH_LENGTH)
	along_z.material = material
	var first: float = RoadMap.LINES[0]
	var length: float = RoadMap.LINES[-1] - first
	var count := floori(length / DASH_PERIOD)
	var step := length / count
	for axis: float in RoadMap.LINES:
		for k: int in count:
			var along := first + (k + 0.5) * step
			_add_dash(line, along_x, Vector2(along, axis))
			_add_dash(line, along_z, Vector2(axis, along))

func _add_dash(parent: Node3D, mesh: PlaneMesh, spot: Vector2) -> void:
	var dash := MeshInstance3D.new()
	dash.mesh = mesh
	dash.position = Vector3(spot.x, ROAD_LIFT * 2.0, spot.y)
	parent.add_child(dash)

## Słupki i niskie bryły przy każdym odcinku, żeby było czuć ruch.
func _build_roadside_obstacles() -> void:
	var index := 0
	for axis: float in RoadMap.LINES:
		for i: int in range(1, RoadMap.LINES.size()):
			var from: float = RoadMap.LINES[i - 1]
			var to: float = RoadMap.LINES[i]
			for vertical: bool in [false, true]:
				for fraction: float in ROADSIDE_SPOTS:
					var along := lerpf(from, to, fraction) + _rng.randf_range(-ALONG_JITTER, ALONG_JITTER)
					var side := 1.0 if _rng.randf() < 0.5 else -1.0
					var across := axis + side * _rng.randf_range(ROADSIDE_MIN, ROADSIDE_MAX)
					var spot := Vector2(across, along) if vertical else Vector2(along, across)
					if index % 2 == 0:
						_add_post(spot, _rng.randf_range(2.0, 3.5))
					else:
						_add_block(spot, Vector3(
							_rng.randf_range(2.0, 3.5),
							_rng.randf_range(1.0, 3.0),
							_rng.randf_range(2.0, 3.5),
						))
					index += 1

## Po jednym dużym budynku w każdym kwartale, jako punkty orientacyjne.
func _build_buildings() -> void:
	for column: int in range(1, RoadMap.LINES.size()):
		for row: int in range(1, RoadMap.LINES.size()):
			var center := Vector2(
				(RoadMap.LINES[column - 1] + RoadMap.LINES[column]) / 2.0,
				(RoadMap.LINES[row - 1] + RoadMap.LINES[row]) / 2.0,
			)
			var jitter := Vector2(
				_rng.randf_range(-BUILDING_JITTER, BUILDING_JITTER),
				_rng.randf_range(-BUILDING_JITTER, BUILDING_JITTER),
			)
			_add_block(center + jitter, Vector3(
				_rng.randf_range(15.0, 35.0),
				_rng.randf_range(6.0, 18.0),
				_rng.randf_range(15.0, 35.0),
			))

func _add_post(spot: Vector2, height: float) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.25
	mesh.bottom_radius = 0.25
	mesh.height = height
	var shape := CylinderShape3D.new()
	shape.radius = 0.25
	shape.height = height
	_add_obstacle(mesh, shape, Vector3(spot.x, height / 2.0, spot.y))

func _add_block(spot: Vector2, size: Vector3) -> void:
	var mesh := BoxMesh.new()
	mesh.size = size
	var shape := BoxShape3D.new()
	shape.size = size
	_add_obstacle(mesh, shape, Vector3(spot.x, size.y / 2.0, spot.y))

func _add_obstacle(mesh: PrimitiveMesh, shape: Shape3D, at: Vector3) -> void:
	var body := _add_body(shape, at)
	body.add_to_group(&"obstacle")
	var color := OBSTACLE_COLORS[_rng.randi_range(0, OBSTACLE_COLORS.size() - 1)]
	_add_mesh(body, mesh, color)

func _add_body(shape: Shape3D, at: Vector3) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = at
	var collision := CollisionShape3D.new()
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body

func _add_mesh(parent: Node3D, mesh: PrimitiveMesh, color: Color, at := Vector3.ZERO) -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	mesh.material = material
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.position = at
	parent.add_child(instance)
