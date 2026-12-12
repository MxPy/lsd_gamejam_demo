extends Control
## Lewarek skrzyni H: przeciąganie gałki myszą, tylko przy wciśniętym sprzęgle.
## Geometrię ruchu liczy h_pattern.gd, tu są piksele, wejście i rysowanie.

signal gear_selected(gear: int)

const Gearbox := preload("res://car/gearbox.gd")
const HPattern := preload("res://ui/h_pattern.gd")

## Układ siatki jako ułamki rozmiaru: środkowa kolumna i rząd oraz odstęp.
const _CENTER := 0.5
const _SPACING := 0.3

## Od takiego wychylenia gałka pada przerzuca lewarek.
const _STICK_PUSH := 0.7
## Poniżej tej składowej kierunek liczy się jako prosty, nie na ukos (sin 22,5°).
const _STICK_DIAGONAL := 0.38

const _GRAB_RADIUS := 28.0
const _KNOB_RADIUS := 18.0
const _CHANNEL_WIDTH := 12.0
const _LABEL_GAP := 28.0
const _FONT_SIZE := 18

const _PLATE_COLOR := Color(0.12, 0.12, 0.14)
const _CHANNEL_COLOR := Color(0.03, 0.03, 0.04)
const _LABEL_COLOR := Color(0.85, 0.85, 0.85)
const _KNOB_COLOR := Color(0.85, 0.25, 0.2)
const _LOCKED_KNOB_COLOR := Color(0.45, 0.45, 0.48)

## Pozycja gałki w przestrzeni siatki h_pattern.gd.
var knob: Vector2 = Vector2(1, 0)
var blocked_gears: Array[int] = []
var clutch_pressed: bool = false:
	set(value):
		if value == clutch_pressed:
			return
		clutch_pressed = value
		if not value:
			end_drag()
		queue_redraw()
var dragging: bool = false

var _gear: int = Gearbox.NEUTRAL
## Od kursora do środka gałki w chwili złapania (px), żeby nie skakała pod kursor.
var _grab_offset := Vector2.ZERO

func _notification(what: int) -> void:
	# bez fokusu puszczenie myszy może nie dotrzeć
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		end_drag()

## Prawa gałka pada: wychylenie wskazuje miejsce w układzie H, w bok = luz.
## Po puszczeniu gałki bieg zostaje.
func _process(_delta: float) -> void:
	if not clutch_pressed or dragging:
		return
	var stick: Vector2 = Input.get_vector(&"shift_left", &"shift_right", &"shift_up", &"shift_down", 0.2)
	if stick.length() < _STICK_PUSH:
		return
	var direction := stick.normalized()
	var target := Vector2(1, 0)
	if absf(direction.x) > _STICK_DIAGONAL:
		target.x += signf(direction.x)
	if absf(direction.y) > _STICK_DIAGONAL:
		target.y = signf(direction.y)
	var next: Vector2 = HPattern.constrain(knob, target, blocked_gears)
	if next != knob:
		_move_knob(next)

func _gui_input(event: InputEvent) -> void:
	# bez akcji z Input Map: wciśnięty Shift nie może przeszkadzać
	var button := event as InputEventMouseButton
	if button != null:
		if button.button_index != MOUSE_BUTTON_LEFT:
			return
		if button.pressed:
			begin_drag(button.position)
		else:
			end_drag()
		accept_event()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and dragging:
		drag_to(motion.position)
		accept_event()

func grid_to_pixels(p: Vector2) -> Vector2:
	return size * Vector2(_CENTER + (p.x - 1.0) * _SPACING, _CENTER + p.y * _SPACING)

## Ustawia gałkę zgodnie z biegiem auta, bez sygnału; w trakcie przeciągania nic nie robi.
func show_gear(gear: int) -> void:
	if dragging:
		return
	_gear = gear
	if HPattern.gear_at(knob) != gear:
		knob = HPattern.position_of(gear, knob)
		queue_redraw()

## Łapie gałkę; false bez sprzęgła albo gdy kliknięto obok.
func begin_drag(pixel: Vector2) -> bool:
	if not clutch_pressed or pixel.distance_to(grid_to_pixels(knob)) > _GRAB_RADIUS:
		return false
	dragging = true
	_grab_offset = grid_to_pixels(knob) - pixel
	return true

func drag_to(pixel: Vector2) -> void:
	if dragging:
		_move_knob(HPattern.constrain(knob, _pixels_to_grid(pixel + _grab_offset), blocked_gears))

func end_drag() -> void:
	if not dragging:
		return
	dragging = false
	_move_knob(HPattern.release(knob, blocked_gears))

func _pixels_to_grid(pixel: Vector2) -> Vector2:
	var relative := (pixel / size - Vector2(_CENTER, _CENTER)) / _SPACING
	return relative + Vector2(1, 0)

func _move_knob(pos: Vector2) -> void:
	knob = pos
	queue_redraw()
	var gear: int = HPattern.gear_at(knob)
	if gear != _gear:
		_gear = gear
		gear_selected.emit(gear)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _PLATE_COLOR)
	draw_line(grid_to_pixels(Vector2(0, 0)), grid_to_pixels(Vector2(2, 0)), _CHANNEL_COLOR, _CHANNEL_WIDTH)
	for column: int in 3:
		var top := Vector2(column, -1)
		var bottom := Vector2(column, 1)
		draw_line(grid_to_pixels(top), grid_to_pixels(bottom), _CHANNEL_COLOR, _CHANNEL_WIDTH)
		_draw_label(Gearbox.label(HPattern.gear_at(top)), grid_to_pixels(top) + Vector2(0, -_LABEL_GAP))
		_draw_label(Gearbox.label(HPattern.gear_at(bottom)), grid_to_pixels(bottom) + Vector2(0, _LABEL_GAP))
	_draw_label(Gearbox.label(Gearbox.NEUTRAL), grid_to_pixels(Vector2(2, 0)) + Vector2(_LABEL_GAP, 0))
	draw_circle(grid_to_pixels(knob), _KNOB_RADIUS, _KNOB_COLOR if clutch_pressed else _LOCKED_KNOB_COLOR)

func _draw_label(text: String, center: Vector2) -> void:
	var font := get_theme_default_font()
	var text_size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _FONT_SIZE)
	var baseline := center + Vector2(-text_size.x / 2.0, font.get_ascent(_FONT_SIZE) - text_size.y / 2.0)
	draw_string(font, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _FONT_SIZE, _LABEL_COLOR)
