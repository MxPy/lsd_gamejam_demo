extends Control
## Dźwigienka kierunkowskazu za kierownicą: w dół = lewy, w górę = prawy, sama wraca na środek.

## Oś kolumny kierownicy od lewej i od dołu, jak w scenie.
const _PIVOT_X := 300.0
const _PIVOT_UP := 40.0
const _LENGTH := 235.0
const _GRIP_LENGTH := 55.0
## Spoczynek: w lewo i trochę w górę, żeby koniec wystawał zza wieńca (stopnie).
const _REST_ANGLE := 195.0
const _TILT := 11.0
## Jak szybko dźwigienka przeskakuje (stopnie/s).
const _SPEED := 140.0

const _ARM_COLOR := Color(0.07, 0.07, 0.08)
const _GRIP_COLOR := Color(0.2, 0.2, 0.23)
const _RING_COLOR := Color(0.85, 0.85, 0.85)

## -1 = lewy kierunek, 0 = wyłączony, 1 = prawy.
var direction: int = 0

var _angle: float = _REST_ANGLE

func _ready() -> void:
	resized.connect(queue_redraw)

func _process(delta: float) -> void:
	var target: float = _REST_ANGLE + _TILT * direction
	if _angle != target:
		_angle = move_toward(_angle, target, _SPEED * delta)
		queue_redraw()

func _draw() -> void:
	var pivot := Vector2(_PIVOT_X, size.y - _PIVOT_UP)
	var along := Vector2.from_angle(deg_to_rad(_angle))
	var tip := pivot + along * _LENGTH
	draw_line(pivot, tip, _ARM_COLOR, 12.0, true)
	draw_line(tip - along * _GRIP_LENGTH, tip, _GRIP_COLOR, 20.0, true)
	draw_circle(tip, 10.0, _GRIP_COLOR)
	draw_line(tip - along * 12.0 - along.orthogonal() * 10.0, tip - along * 12.0 + along.orthogonal() * 10.0, _RING_COLOR, 3.0)
