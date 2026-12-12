extends Control
## Okrągły zegar ze wskazówką: skala od 0 do max_value na łuku 270°.

const _START := PI * 0.75
const _SWEEP := PI * 1.5
const _FONT_SIZE := 11

const _FACE_COLOR := Color(0.05, 0.05, 0.06)
const _RING_COLOR := Color(0.45, 0.45, 0.48)
const _SCALE_COLOR := Color(0.9, 0.9, 0.9)
const _RED_COLOR := Color(0.9, 0.2, 0.15)
const _NEEDLE_COLOR := Color(1.0, 0.4, 0.1)

@export var max_value: float = 100.0
## Co ile kreska z liczbą.
@export var major_step: float = 10.0
## Od tej wartości czerwone pole; poniżej zera: brak.
@export var red_from: float = -1.0
## Liczby na skali to wartość podzielona przez to.
@export var label_divisor: float = 1.0
@export var caption: String = ""

var value: float = 0.0:
	set(new_value):
		if is_equal_approx(new_value, value):
			return
		value = new_value
		queue_redraw()

func _draw() -> void:
	var center := size / 2.0
	var radius := minf(size.x, size.y) / 2.0
	draw_circle(center, radius, _FACE_COLOR)
	draw_arc(center, radius - 1.0, 0.0, TAU, 48, _RING_COLOR, 2.0, true)
	if red_from >= 0.0:
		draw_arc(center, radius - 6.0, _angle(red_from), _angle(max_value), 16, _RED_COLOR, 4.0, true)
	var font := get_theme_default_font()
	for i: int in floori(max_value / major_step) + 1:
		var mark := i * major_step
		var direction := Vector2.from_angle(_angle(mark))
		draw_line(center + direction * (radius - 9.0), center + direction * (radius - 3.0), _SCALE_COLOR, 2.0, true)
		_draw_centered(font, str(roundi(mark / label_divisor)), center + direction * (radius - 17.0), _FONT_SIZE)
	_draw_centered(font, caption, center + Vector2(0, radius * 0.45), _FONT_SIZE)
	var needle := Vector2.from_angle(_angle(value))
	draw_line(center - needle * 6.0, center + needle * (radius - 10.0), _NEEDLE_COLOR, 3.0, true)
	draw_circle(center, 5.0, _NEEDLE_COLOR)

func _angle(at: float) -> float:
	return _START + _SWEEP * clampf(at / max_value, 0.0, 1.0)

func _draw_centered(font: Font, text: String, center: Vector2, font_size: int) -> void:
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var baseline := center + Vector2(-text_size.x / 2.0, font.get_ascent(font_size) - text_size.y / 2.0)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, _SCALE_COLOR)
