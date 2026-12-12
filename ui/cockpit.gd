extends Control
## Kokpit 2D: deska, kierownica, liczniki, kontrolki i lewarek.
## Tylko pokazuje podany stan i zgłasza wybrany bieg; o aucie nic nie wie.

signal gear_selected(gear: int)

const Gearbox := preload("res://car/gearbox.gd")
const GearLever := preload("res://ui/gear_lever.gd")

## Obrót kierownicy przy pełnym skręcie.
const _WHEEL_TURN := PI / 2.0
## Tyle strzałka świeci i tyle jest zgaszona (s).
const _BLINK_PERIOD := 0.4
const _ARROW_COLOR := Color(0.3, 0.95, 0.35)

@onready var _wheel: Control = %SteeringWheel
@onready var _speed_label: Label = %SpeedLabel
@onready var _gear_label: Label = %GearLabel
@onready var _clutch_label: Label = %ClutchLabel
@onready var _lever: GearLever = %GearLever
@onready var _left_arrow: Control = %LeftArrow
@onready var _right_arrow: Control = %RightArrow

var _left: bool = false
var _right: bool = false
var _blink_time: float = 0.0

func _ready() -> void:
	_lever.gear_selected.connect(gear_selected.emit)
	_left_arrow.draw.connect(_draw_arrow.bind(_left_arrow, Vector2.LEFT))
	_right_arrow.draw.connect(_draw_arrow.bind(_right_arrow, Vector2.RIGHT))
	_update_arrows()

func _process(delta: float) -> void:
	_blink_time = fmod(_blink_time + delta, _BLINK_PERIOD * 2.0)
	_update_arrows()

func show_state(speed_kmh: float, gear: int, clutch: bool, steer: float, left: bool, right: bool) -> void:
	_speed_label.text = "%d km/h" % roundi(speed_kmh)
	_gear_label.text = Gearbox.label(gear)
	_clutch_label.visible = clutch
	# przed sprzęgłem: w klatce jego puszczenia gear jest jeszcze sprzed przeskoku gałki,
	# a dopóki lewarek przeciąga, show_gear go nie rusza
	_lever.show_gear(gear)
	_lever.clutch_pressed = clutch
	_wheel.rotation = steer * _WHEEL_TURN
	if left != _left or right != _right:
		_left = left
		_right = right
		# włączona strzałka zapala się od razu
		_blink_time = 0.0
		_update_arrows()

## Wołać przed show_state: lewarek musi znać blokady, zanim dostanie stan sprzęgła.
func set_blocked_gears(gears: Array[int]) -> void:
	_lever.blocked_gears = gears

func _update_arrows() -> void:
	var lit := _blink_time < _BLINK_PERIOD
	_left_arrow.visible = _left and lit
	_right_arrow.visible = _right and lit

## Trójkąt z grotem w stronę direction, wypełniający kontrolkę.
func _draw_arrow(arrow: Control, direction: Vector2) -> void:
	var half := arrow.size / 2.0
	var tip := half + direction * half.x
	var back_x := half.x - direction.x * half.x
	arrow.draw_colored_polygon(
		PackedVector2Array([tip, Vector2(back_x, 0.0), Vector2(back_x, arrow.size.y)]),
		_ARROW_COLOR,
	)
