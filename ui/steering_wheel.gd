extends Control
## Kierownica: kształt zastępczy. Kokpit obraca ją przez rotation wokół środka.

const _RIM_WIDTH := 22.0
const _SPOKE_WIDTH := 16.0
const _HUB_RADIUS := 32.0
const _MARK_HALF_ANGLE := 0.07

const _RIM_COLOR := Color(0.05, 0.05, 0.06)
const _SPOKE_COLOR := Color(0.2, 0.2, 0.23)
const _MARK_COLOR := Color(0.85, 0.85, 0.85)

const _BUTTON_RADIUS := 14.0
## Tyle przycisk zostaje wciśnięty (s).
const _PRESS_TIME := 0.15
const _BUTTON_COLOR := Color(0.38, 0.38, 0.42)
const _BUTTON_PRESSED_COLOR := Color(0.12, 0.12, 0.14)
const _BUTTON_ON_COLOR := Color(0.3, 1.0, 0.53)

## Pierścień przycisku tempomatu świeci, gdy tempomat działa.
var cruise_on: bool = false:
	set(value):
		if value != cruise_on:
			cruise_on = value
			queue_redraw()

var _press_left: float = 0.0

func press_cruise() -> void:
	_press_left = _PRESS_TIME
	queue_redraw()

func _process(delta: float) -> void:
	if _press_left > 0.0:
		_press_left -= delta
		if _press_left <= 0.0:
			queue_redraw()

func _ready() -> void:
	# jako ułamek rozmiaru: rozmiar ze sceny jest znany przed wejściem do drzewa,
	# więc NOTIFICATION_RESIZED nie przychodzi
	pivot_offset_ratio = Vector2(0.5, 0.5)

func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0 - _RIM_WIDTH / 2.0
	for direction: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
		draw_line(center, center + direction * radius, _SPOKE_COLOR, _SPOKE_WIDTH)
	draw_circle(center, _HUB_RADIUS, _SPOKE_COLOR)
	var button := center + Vector2(radius * 0.6, 0.0)
	var pressed := _press_left > 0.0
	var button_radius := _BUTTON_RADIUS - (3.0 if pressed else 0.0)
	draw_circle(button, _BUTTON_RADIUS + 3.0, _BUTTON_ON_COLOR if cruise_on else _RIM_COLOR)
	draw_circle(button, button_radius, _BUTTON_PRESSED_COLOR if pressed else _BUTTON_COLOR)
	# wskazówka licznika: symbol tempomatu
	draw_arc(button, button_radius * 0.55, PI, TAU, 12, _MARK_COLOR, 2.0, true)
	draw_line(button, button + Vector2(4.0, -5.0), _MARK_COLOR, 2.0, true)
	draw_arc(center, radius, 0.0, TAU, 64, _RIM_COLOR, _RIM_WIDTH, true)
	# znacznik na górze wieńca, żeby było widać obrót
	draw_arc(center, radius, -PI / 2.0 - _MARK_HALF_ANGLE, -PI / 2.0 + _MARK_HALF_ANGLE, 8, _MARK_COLOR, _RIM_WIDTH)
