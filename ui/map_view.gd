extends Control
## Mapa z telefonu na cały ekran: ulice, trasa, auto i cel. Północ (-Z) u góry; klik albo Esc zamyka.

## Klik albo Esc; chowaniem (z animacją) zajmuje się kokpit.
signal close_requested

const RoadMap := preload("res://world/road_map.gd")
const Phone := preload("res://ui/phone.gd")

## Połowa boku pokazywanego obszaru (m).
const _VIEW_HALF := 260.0
const _HEADER := 30.0
const _FONT_SIZE := 18

const _BACKGROUND_COLOR := Color(0.1, 0.13, 0.17)
const _ROAD_COLOR := Color(0.42, 0.44, 0.5)
const _ROUTE_COLOR := Color(0.2, 0.65, 1.0)
const _CAR_COLOR := Color(1.0, 0.8, 0.05)
const _DESTINATION_COLOR := Color(0.95, 0.25, 0.2)

var _route := PackedVector2Array()
var _car_position := Vector2.ZERO
var _car_heading := Vector2.UP
var _destination := Vector2.ZERO
var _distance: float = 0.0
var _arrived: bool = false

func show_route(route: PackedVector2Array, car_position: Vector2, car_heading: Vector2, destination: Vector2, distance: float, arrived: bool) -> void:
	_route = route
	_car_position = car_position
	_car_heading = car_heading.normalized()
	_destination = destination
	_distance = distance
	_arrived = arrived
	if visible:
		queue_redraw()

func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		close_requested.emit()
		accept_event()

func _unhandled_input(event: InputEvent) -> void:
	if visible and event.is_action_pressed(&"ui_cancel"):
		close_requested.emit()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), _BACKGROUND_COLOR)
	var first: float = RoadMap.LINES[0]
	var last: float = RoadMap.LINES[-1]
	for line: float in RoadMap.LINES:
		draw_line(_to_map(Vector2(line, first)), _to_map(Vector2(line, last)), _ROAD_COLOR, 5.0)
		draw_line(_to_map(Vector2(first, line)), _to_map(Vector2(last, line)), _ROAD_COLOR, 5.0)
	for i: int in range(1, _route.size()):
		draw_line(_to_map(_route[i - 1]), _to_map(_route[i]), _ROUTE_COLOR, 5.0)
		draw_circle(_to_map(_route[i - 1]), 2.5, _ROUTE_COLOR)
	draw_circle(_to_map(_destination), 8.0, _DESTINATION_COLOR)
	draw_circle(_to_map(_destination), 3.0, Color.WHITE)
	var car := _to_map(_car_position)
	var side := _car_heading.orthogonal()
	draw_colored_polygon(PackedVector2Array([
		car + _car_heading * 11.0,
		car - _car_heading * 7.0 + side * 7.0,
		car - _car_heading * 7.0 - side * 7.0,
	]), _CAR_COLOR)
	var text := "Jesteś na miejscu" if _arrived else "Do celu: " + Phone.format_distance(_distance)
	draw_string(get_theme_default_font(), Vector2(0.0, 22.0), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, _FONT_SIZE)

## (x, z) świata na piksele pod nagłówkiem; -Z to góra mapy.
func _to_map(point: Vector2) -> Vector2:
	var area := Vector2(size.x, size.y - _HEADER)
	var scale_factor := minf(area.x, area.y) / (_VIEW_HALF * 2.0)
	return Vector2(0.0, _HEADER) + area / 2.0 + point * scale_factor
