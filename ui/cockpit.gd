extends Control
## Kokpit 2D: deska, kierownica, liczniki, kontrolki i lewarek.
## Tylko pokazuje podany stan i zgłasza wybrany bieg; o aucie nic nie wie.

signal gear_selected(gear: int)

const Gearbox := preload("res://car/gearbox.gd")
const GearLever := preload("res://ui/gear_lever.gd")
const Gauge := preload("res://ui/gauge.gd")
const DebugMenu := preload("res://ui/debug_menu.gd")
const Phone := preload("res://ui/phone.gd")
const MapView := preload("res://ui/map_view.gd")

## Obrót kierownicy przy pełnym skręcie (stopnie), jak w aucie: 2,5 obrotu od oporu do oporu.
const _WHEEL_TURN_DEGREES := 450.0
## Tyle strzałka świeci i tyle jest zgaszona (s).
const _BLINK_PERIOD := 0.4
const _ARROW_COLOR := Color(1.0, 0.8, 0.05)
const _ARROW_OFF_COLOR := Color(0.25, 0.2, 0.07)

@onready var _wheel: Control = %SteeringWheel
@onready var _speedometer: Gauge = %Speedometer
@onready var _tachometer: Gauge = %Tachometer
@onready var _debug: DebugMenu = %DebugMenu
@onready var _phone: Phone = %Phone
@onready var _map: MapView = %MapView
@onready var _lever: GearLever = %GearLever
@onready var _left_arrow: Control = %LeftArrow
@onready var _right_arrow: Control = %RightArrow

var _left: bool = false
var _right: bool = false
var _blink_time: float = 0.0

func _ready() -> void:
	_lever.gear_selected.connect(gear_selected.emit)
	_phone.clicked.connect(func() -> void: _map.visible = not _map.visible)
	_left_arrow.draw.connect(_draw_arrow.bind(_left_arrow, Vector2.LEFT))
	_right_arrow.draw.connect(_draw_arrow.bind(_right_arrow, Vector2.RIGHT))
	_update_arrows()

func _process(delta: float) -> void:
	_blink_time = fmod(_blink_time + delta, _BLINK_PERIOD * 2.0)
	_update_arrows()

func show_state(speed_kmh: float, rpm: float, gear: int, clutch: bool, steer: float, left: bool, right: bool) -> void:
	_speedometer.value = speed_kmh
	_tachometer.value = rpm
	_debug.show_values(speed_kmh, rpm, gear, clutch, steer * _WHEEL_TURN_DEGREES)
	# przed sprzęgłem: w klatce jego puszczenia gear jest jeszcze sprzed przeskoku gałki,
	# a dopóki lewarek przeciąga, show_gear go nie rusza
	_lever.show_gear(gear)
	_lever.clutch_pressed = clutch
	_wheel.rotation = steer * deg_to_rad(_WHEEL_TURN_DEGREES)
	if left != _left or right != _right:
		_left = left
		_right = right
		# włączona strzałka zapala się od razu
		_blink_time = 0.0
		_update_arrows()

## Stan nawigacji dla telefonu i dużej mapy.
func show_gps(route: PackedVector2Array, car_position: Vector2, car_heading: Vector2, destination: Vector2, distance: float, arrived: bool) -> void:
	_phone.show_distance(distance, arrived)
	_map.show_route(route, car_position, car_heading, destination, distance, arrived)

## Wołać przed show_state: lewarek musi znać blokady, zanim dostanie stan sprzęgła.
func set_blocked_gears(gears: Array[int]) -> void:
	_lever.blocked_gears = gears

func _update_arrows() -> void:
	_left_arrow.queue_redraw()
	_right_arrow.queue_redraw()

## Trójkąt z grotem w stronę direction, wypełniający kontrolkę; zgaszony zostaje ciemny.
func _draw_arrow(arrow: Control, direction: Vector2) -> void:
	var on: bool = _left if direction == Vector2.LEFT else _right
	var lit: bool = on and _blink_time < _BLINK_PERIOD
	var half := arrow.size / 2.0
	var tip := half + direction * half.x
	var back_x := half.x - direction.x * half.x
	arrow.draw_colored_polygon(
		PackedVector2Array([tip, Vector2(back_x, 0.0), Vector2(back_x, arrow.size.y)]),
		_ARROW_COLOR if lit else _ARROW_OFF_COLOR,
	)
