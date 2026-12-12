extends Control
## Lusterko wsteczne: obraz 3D za autem przez tylną szybę.
## Klik przestawia je na tylną kanapę i z powrotem.

const BackSeat := preload("res://ui/back_seat.gd")

const _BORDER := 6.0
## Poziomy kąt widzenia (stopnie).
const _FOV := 70.0

const _HOUSING_COLOR := Color(0.05, 0.05, 0.06)
const _CABIN_COLOR := Color(0.1, 0.09, 0.09)

var _viewport := SubViewport.new()
var _camera := Camera3D.new()
var _glass := Control.new()
var _window_frame := Control.new()
var _back_seat := BackSeat.new()

func _ready() -> void:
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var glass_size := size - Vector2.ONE * _BORDER * 2.0

	# świat jest wspólny z głównym widokiem, więc kamera widzi tę samą drogę
	_viewport.size = Vector2i(glass_size * 2.0)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_camera.keep_aspect = Camera3D.KEEP_WIDTH
	_camera.fov = _FOV
	_viewport.add_child(_camera)
	add_child(_viewport)

	_glass.position = Vector2.ONE * _BORDER
	_glass.size = glass_size
	_glass.clip_contents = true
	_glass.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_glass)

	var picture := TextureRect.new()
	picture.texture = _viewport.get_texture()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.flip_h = true
	for layer: Control in [picture, _window_frame, _back_seat]:
		layer.size = glass_size
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_glass.add_child(layer)
	_window_frame.draw.connect(_draw_window_frame)
	_back_seat.hide()

func show_view(view: Transform3D) -> void:
	_camera.global_transform = view

func toggle_back_seat() -> void:
	_back_seat.visible = not _back_seat.visible
	_window_frame.visible = not _back_seat.visible

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		toggle_back_seat()
		accept_event()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _HOUSING_COLOR)

## Rama tylnej szyby, półka i zagłówki, czyli to, co widać z wnętrza.
func _draw_window_frame() -> void:
	var w := _window_frame.size.x
	var h := _window_frame.size.y
	_window_frame.draw_rect(Rect2(0.0, 0.0, w, h * 0.1), _CABIN_COLOR)
	_window_frame.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w * 0.13, 0), Vector2(w * 0.04, h), Vector2(0, h)]), _CABIN_COLOR)
	_window_frame.draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w * 0.87, 0), Vector2(w * 0.96, h), Vector2(w, h)]), _CABIN_COLOR)
	_window_frame.draw_rect(Rect2(0.0, h * 0.84, w, h * 0.16), _CABIN_COLOR)
	for x: float in [0.22, 0.66]:
		_window_frame.draw_rect(Rect2(w * x, h * 0.68, w * 0.12, h * 0.2), _CABIN_COLOR)
