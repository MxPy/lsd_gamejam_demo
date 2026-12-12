extends Node
## Scena główna: łączy auto z kokpitem. Auto nie zna interfejsu.

const Car := preload("res://car/car.gd")
const Cockpit := preload("res://ui/cockpit.gd")

@onready var _car: Car = %Car
@onready var _cockpit: Cockpit = %Cockpit

func _ready() -> void:
	_cockpit.gear_selected.connect(_car.set_gear)

func _process(_delta: float) -> void:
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
