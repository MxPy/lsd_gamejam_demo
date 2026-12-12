extends Node3D
## Świat testowy: teren, niewidzialne ściany, droga w pętli i przeszkody.
## Geometria powstaje przy starcie gry; stały seed daje zawsze ten sam układ.

## Rogi osi drogi jako (x, z).
const ROAD_MIN := Vector2(-100.0, -75.0)
const ROAD_MAX := Vector2(0.0, 75.0)
const ROAD_WIDTH := 10.0
## Tuż nad terenem, żeby droga z nim nie migotała.
const ROAD_LIFT := 0.02

## Przerywana linia środkowa: długość kreski, odstęp kreska + przerwa i szerokość.
const DASH_LENGTH := 3.0
const DASH_PERIOD := 6.0
const DASH_WIDTH := 0.2

const HALF_SIZE := 200.0
const WALL_HEIGHT := 5.0
const WALL_THICKNESS := 1.0

## Przeszkody przy drodze na każdy długi i krótki bok pętli (razem 24).
const PER_LONG_SIDE := 7
const PER_SHORT_SIDE := 5
## Odsunięcie od osi drogi; także najmniejsza odległość od rogu wzdłuż boku.
const ROADSIDE_MIN := 8.0
const ROADSIDE_MAX := 14.0
const ALONG_JITTER := 2.0

const LANDMARK_COUNT := 6
const LANDMARK_MIN := 25.0
const LANDMARK_MAX := 80.0
const LANDMARK_SPACING := 20.0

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
	_build_road()
	_build_centre_line()
	_build_roadside_obstacles()
	_build_landmarks()

## Odległość punktu (x, z) od osi drogi.
static func distance_to_road(point: Vector2) -> float:
	var outside := point.distance_to(point.clamp(ROAD_MIN, ROAD_MAX))
	if outside > 0.0:
		return outside
	var from_min := point - ROAD_MIN
	var from_max := ROAD_MAX - point
	return minf(minf(from_min.x, from_min.y), minf(from_max.x, from_max.y))

func _build_ground() -> void:
	var size := HALF_SIZE * 2.0
	var shape := BoxShape3D.new()
	shape.size = Vector3(size, 1.0, size)
	var body := _add_body(shape, Vector3(0.0, -0.5, 0.0))
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(size, size)
	# Siatka leży na górnej ścianie bryły kolizji (y = 0).
	_add_mesh(body, mesh, GROUND_COLOR, Vector3(0.0, 0.5, 0.0))

func _build_walls() -> void:
	var along_z := Vector3(WALL_THICKNESS, WALL_HEIGHT, HALF_SIZE * 2.0)
	var along_x := Vector3(HALF_SIZE * 2.0, WALL_HEIGHT, WALL_THICKNESS)
	var y := WALL_HEIGHT / 2.0
	for side: float in [-1.0, 1.0]:
		var west_east := BoxShape3D.new()
		west_east.size = along_z
		_add_body(west_east, Vector3(side * HALF_SIZE, y, 0.0)).add_to_group(&"wall")
		var north_south := BoxShape3D.new()
		north_south.size = along_x
		_add_body(north_south, Vector3(0.0, y, side * HALF_SIZE)).add_to_group(&"wall")

func _build_road() -> void:
	var length := ROAD_MAX - ROAD_MIN
	var center := (ROAD_MIN + ROAD_MAX) / 2.0
	# Boki wzdłuż Z obejmują rogi, boki wzdłuż X mieszczą się między nimi,
	# więc płaszczyzny nie nakładają się na siebie.
	for x: float in [ROAD_MIN.x, ROAD_MAX.x]:
		_add_road_strip(Vector2(ROAD_WIDTH, length.y + ROAD_WIDTH), Vector2(x, center.y))
	for z: float in [ROAD_MIN.y, ROAD_MAX.y]:
		_add_road_strip(Vector2(length.x - ROAD_WIDTH, ROAD_WIDTH), Vector2(center.x, z))

func _add_road_strip(size: Vector2, center: Vector2) -> void:
	var mesh := PlaneMesh.new()
	mesh.size = size
	_add_mesh(self, mesh, ROAD_COLOR, Vector3(center.x, ROAD_LIFT, center.y))

## Sama grafika, bez kolizji: kreski na osi drogi, żeby było widać ruch.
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
	var corners := _loop_corners()
	for i: int in corners.size():
		var from := corners[i]
		var to := corners[(i + 1) % corners.size()]
		var direction := from.direction_to(to)
		var count := floori(from.distance_to(to) / DASH_PERIOD)
		var step := from.distance_to(to) / count
		for k: int in count:
			var spot := from + direction * (k + 0.5) * step
			var dash := MeshInstance3D.new()
			dash.mesh = along_z if is_zero_approx(direction.x) else along_x
			dash.position = Vector3(spot.x, ROAD_LIFT * 2.0, spot.y)
			line.add_child(dash)

## Rogi pętli w kolejności objazdu, jako (x, z).
func _loop_corners() -> Array[Vector2]:
	return [
		ROAD_MAX,
		Vector2(ROAD_MAX.x, ROAD_MIN.y),
		ROAD_MIN,
		Vector2(ROAD_MIN.x, ROAD_MAX.y),
	]

## Słupki i niskie bryły po obu stronach drogi, żeby było czuć ruch.
func _build_roadside_obstacles() -> void:
	var corners := _loop_corners()
	var index := 0
	for i: int in corners.size():
		var from := corners[i]
		var to := corners[(i + 1) % corners.size()]
		var direction := from.direction_to(to)
		# Przy tej kolejności rogów jest to kierunek do wnętrza pętli.
		var inward := Vector2(direction.y, -direction.x)
		var count := PER_LONG_SIDE if is_zero_approx(direction.x) else PER_SHORT_SIDE
		var step := from.distance_to(to) / count
		for k: int in count:
			var along := (k + 0.5) * step + _rng.randf_range(-ALONG_JITTER, ALONG_JITTER)
			var side := 1.0 if index % 2 == 0 else -1.0
			var offset := _rng.randf_range(ROADSIDE_MIN, ROADSIDE_MAX)
			var spot := from + direction * along + inward * side * offset
			# Na zmianę: dwa słupki, dwie bryły (po jednym z każdej strony drogi).
			if index % 4 < 2:
				_add_post(spot, _rng.randf_range(2.0, 3.5))
			else:
				_add_block(spot, Vector3(
					_rng.randf_range(2.0, 3.5),
					_rng.randf_range(1.0, 3.0),
					_rng.randf_range(2.0, 3.5),
				))
			index += 1

## Duże, dalekie bryły jako punkty orientacyjne.
func _build_landmarks() -> void:
	var placed: Array[Vector2] = []
	var limit := HALF_SIZE - 20.0
	while placed.size() < LANDMARK_COUNT:
		var spot := Vector2(_rng.randf_range(-limit, limit), _rng.randf_range(-limit, limit))
		var distance := distance_to_road(spot)
		if distance < LANDMARK_MIN or distance > LANDMARK_MAX:
			continue
		if placed.any(func(other: Vector2) -> bool: return other.distance_to(spot) < LANDMARK_SPACING):
			continue
		placed.append(spot)
		_add_block(spot, Vector3(
			_rng.randf_range(5.0, 9.0),
			_rng.randf_range(6.0, 14.0),
			_rng.randf_range(5.0, 9.0),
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
