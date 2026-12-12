extends Control
## Góra kabiny: podsufitka, słupki, rama szyby, osłony przeciwsłoneczne i mocowanie lusterka.

## Dół słupków, jak góra deski w scenie (ułamek wysokości).
const _DASH_TOP := 0.6
const _HEADER_Y := 30.0
const _VISOR_SIZE := Vector2(230.0, 26.0)
## Odstęp osłon od środka: tyle miejsca zajmuje lusterko.
const _VISOR_GAP := 200.0

const _LINER_COLOR := Color(0.24, 0.22, 0.2)
const _PILLAR_COLOR := Color(0.15, 0.13, 0.12)
const _VISOR_COLOR := Color(0.3, 0.27, 0.24)
const _SEAL_COLOR := Color(0.03, 0.03, 0.03)
const _LAMP_COLOR := Color(0.75, 0.72, 0.62)

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	var w := size.x
	var bottom := size.y * _DASH_TOP
	var left := PackedVector2Array([Vector2(0, 0), Vector2(120, 0), Vector2(96, _HEADER_Y + 8.0), Vector2(30, bottom), Vector2(0, bottom)])
	var right := PackedVector2Array([Vector2(w, 0), Vector2(w - 100, 0), Vector2(w - 78, _HEADER_Y + 8.0), Vector2(w - 24, bottom), Vector2(w, bottom)])
	draw_colored_polygon(left, _PILLAR_COLOR)
	draw_colored_polygon(right, _PILLAR_COLOR)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 0), Vector2(w, 0), Vector2(w, _HEADER_Y + 14.0),
		Vector2(w - 90, _HEADER_Y + 2.0), Vector2(w * 0.5, _HEADER_Y - 6.0),
		Vector2(90, _HEADER_Y + 2.0), Vector2(0, _HEADER_Y + 14.0),
	]), _LINER_COLOR)
	draw_polyline(PackedVector2Array([
		left[3], left[2], Vector2(w * 0.5, _HEADER_Y - 6.0), right[2], right[3],
	]), _SEAL_COLOR, 7.0, true)
	for x: float in [w / 2.0 - _VISOR_GAP - _VISOR_SIZE.x, w / 2.0 + _VISOR_GAP]:
		var visor := Rect2(Vector2(x, 18.0), _VISOR_SIZE)
		draw_rect(visor, _VISOR_COLOR)
		draw_rect(visor, _SEAL_COLOR, false, 2.0)
		draw_line(Vector2(x + 14.0, 18.0), Vector2(x + _VISOR_SIZE.x - 14.0, 18.0), _SEAL_COLOR, 4.0)
	# lampka i nóżka lusterka
	draw_rect(Rect2(w / 2.0 - 30.0, 2.0, 60.0, 12.0), _LAMP_COLOR)
	draw_line(Vector2(w / 2.0, 14.0), Vector2(w / 2.0, 46.0), _SEAL_COLOR, 10.0)
