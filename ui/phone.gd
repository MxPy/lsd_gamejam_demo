extends Control
## Telefon w uchwycie: tylko dystans do celu; klik prosi o pełną mapę.

signal clicked

const _BODY_COLOR := Color(0.03, 0.03, 0.04)
const _SCREEN_COLOR := Color(0.1, 0.18, 0.26)
const _MOUNT_COLOR := Color(0.2, 0.2, 0.22)
const _BEZEL := 7.0

## Telefon wyjęty z uchwytu (pokazuje go duża mapa): zostaje sam uchwyt.
var in_hand: bool = false:
	set(value):
		in_hand = value
		_label.visible = not value
		queue_redraw()

var _label := Label.new()

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_label)

func show_distance(distance: float, arrived: bool) -> void:
	_label.add_theme_font_size_override(&"font_size", 13 if arrived else 19)
	_label.text = "Jesteś\nna miejscu" if arrived else format_distance(distance)

static func format_distance(distance: float) -> String:
	return ("%.2f km" % (distance / 1000.0)).replace(".", ",")

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		clicked.emit()
		accept_event()

func _draw() -> void:
	draw_rect(Rect2(size.x * 0.3, size.y - 4.0, size.x * 0.4, 30.0), _MOUNT_COLOR)
	if in_hand:
		return
	draw_rect(Rect2(Vector2.ZERO, size), _BODY_COLOR)
	draw_rect(Rect2(Vector2.ONE * _BEZEL, size - Vector2.ONE * _BEZEL * 2.0), _SCREEN_COLOR)
