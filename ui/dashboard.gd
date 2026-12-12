extends ColorRect
## Oprawa deski: daszek zegarów, nawiewy i konsola lewarka. Wszystko trzyma dolnej krawędzi.

## Środek kierownicy od lewej i od dołu, jak w scenie.
const _WHEEL_X := 300.0
const _WHEEL_UP := 40.0
const _VISOR_RADIUS := Vector2(190.0, 178.0)
## Szerokość konsoli z lewarkiem przy prawej krawędzi.
const _CONSOLE_WIDTH := 260.0

const _VISOR_COLOR := Color(0.09, 0.08, 0.08)
const _EDGE_COLOR := Color(0.34, 0.29, 0.25)
const _CONSOLE_COLOR := Color(0.13, 0.11, 0.11)
const _VENT_COLOR := Color(0.04, 0.04, 0.05)
const _SLAT_COLOR := Color(0.3, 0.3, 0.33)

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	var visor_center := Vector2(_WHEEL_X, size.y - _WHEEL_UP)
	var visor := PackedVector2Array()
	for i: int in 33:
		var angle := PI + PI * i / 32.0
		visor.append(visor_center + Vector2(cos(angle), sin(angle)) * _VISOR_RADIUS)
	visor.append(Vector2(_WHEEL_X + _VISOR_RADIUS.x, size.y))
	visor.append(Vector2(_WHEEL_X - _VISOR_RADIUS.x, size.y))
	draw_colored_polygon(visor, _VISOR_COLOR)
	draw_polyline(visor.slice(0, 33), _EDGE_COLOR, 6.0, true)

	var console := Rect2(size.x - _CONSOLE_WIDTH, size.y - 240.0, _CONSOLE_WIDTH, 240.0)
	draw_rect(console, _CONSOLE_COLOR)
	draw_rect(console, _EDGE_COLOR, false, 3.0)

	# nawiewy po obu stronach miejsca na telefon
	var middle := (_WHEEL_X + _VISOR_RADIUS.x + console.position.x) / 2.0
	for x: float in [middle - 130.0, middle + 60.0]:
		var vent := Rect2(x, size.y - 190.0, 70.0, 44.0)
		draw_rect(vent, _VENT_COLOR)
		draw_rect(vent, _EDGE_COLOR, false, 2.0)
		for row: int in 3:
			var y := vent.position.y + 11.0 * (row + 1)
			draw_line(Vector2(vent.position.x + 5.0, y), Vector2(vent.end.x - 5.0, y), _SLAT_COLOR, 3.0)
