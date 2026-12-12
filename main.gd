extends Node
## Scena główna: łączy auto i GPS z kokpitem. Auto nie zna interfejsu.

const Car := preload("res://car/car.gd")
const Cockpit := preload("res://ui/cockpit.gd")
const Gps := preload("res://world/gps.gd")

## Oko lusterka względem auta: nad kabiną, patrzy do tyłu.
const _REAR_EYE := Transform3D(Basis(Vector3(-1, 0, 0), Vector3.UP, Vector3(0, 0, -1)), Vector3(0.0, 1.3, 0.3))

@onready var _car: Car = %Car
@onready var _cockpit: Cockpit = %Cockpit

var _gps := Gps.new()

func _ready() -> void:
	_cockpit.gear_selected.connect(_car.set_gear)

func _process(delta: float) -> void:
	_car.controls_enabled = not _cockpit.is_map_open()
	_cockpit.show_rear_view(_car.global_transform * _REAR_EYE)
	_cockpit.show_cruise(_car.cruise_speed * 3.6)
	var car_position := Vector2(_car.position.x, _car.position.z)
	var heading := Vector2(-_car.basis.z.x, -_car.basis.z.z)
	_gps.update(car_position, delta)
	_cockpit.show_gps(_gps.route, car_position, heading, _gps.destination, _gps.distance, _gps.arrived)
	# blokady przed stanem: show_state przekazuje lewarkowi sprzęgło
	_cockpit.set_blocked_gears(_car.blocked_gears())
	_cockpit.show_state(
		_car.speed_kmh(),
		_car.rpm,
		_car.gear,
		_car.clutch_pressed,
		_car.steer_input,
		_car.indicators.left,
		_car.indicators.right,
	)
