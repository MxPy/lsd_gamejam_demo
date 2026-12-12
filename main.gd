extends Node
## Scena główna: łączy auto i GPS z kokpitem. Auto nie zna interfejsu.

const Car := preload("res://car/car.gd")
const Cockpit := preload("res://ui/cockpit.gd")
const Gps := preload("res://world/gps.gd")

@onready var _car: Car = %Car
@onready var _cockpit: Cockpit = %Cockpit

var _gps := Gps.new()

func _ready() -> void:
	_cockpit.gear_selected.connect(_car.set_gear)

func _process(delta: float) -> void:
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
