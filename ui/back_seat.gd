extends Control
## Tylna kanapa z pasażerem: scena 2D z brył zastępczych. Szyba zostaje przezroczysta.

const _CABIN_COLOR := Color(0.1, 0.09, 0.09)
const _SEAT_COLOR := Color(0.28, 0.2, 0.17)
const _SEAM_COLOR := Color(0.18, 0.13, 0.11)
const _FIGURE_COLOR := Color(0.45, 0.62, 0.55)
const _EYE_COLOR := Color(0.03, 0.03, 0.03)

func _draw() -> void:
	var w := size.x
	var h := size.y
	# słupki i podsufitka wokół tylnej szyby
	draw_rect(Rect2(0.0, 0.0, w, h * 0.08), _CABIN_COLOR)
	draw_rect(Rect2(0.0, 0.0, w * 0.07, h), _CABIN_COLOR)
	draw_rect(Rect2(w * 0.93, 0.0, w * 0.07, h), _CABIN_COLOR)
	# oparcie, zagłówki i siedzisko
	draw_rect(Rect2(w * 0.04, h * 0.52, w * 0.92, h * 0.34), _SEAT_COLOR)
	for x: float in [0.14, 0.72]:
		draw_rect(Rect2(w * x, h * 0.34, w * 0.14, h * 0.2), _SEAT_COLOR)
	draw_line(Vector2(w * 0.5, h * 0.52), Vector2(w * 0.5, h * 0.86), _SEAM_COLOR, 3.0)
	draw_rect(Rect2(0.0, h * 0.84, w, h * 0.16), _SEAM_COLOR)
	# postać: tułów, głowa i oczy
	var head := Vector2(w * 0.62, h * 0.36)
	draw_colored_polygon(PackedVector2Array([
		head + Vector2(-h * 0.2, h * 0.16),
		head + Vector2(h * 0.2, h * 0.16),
		head + Vector2(h * 0.36, h * 0.64),
		head + Vector2(-h * 0.36, h * 0.64),
	]), _FIGURE_COLOR)
	draw_circle(head, h * 0.21, _FIGURE_COLOR)
	for side: float in [-1.0, 1.0]:
		draw_circle(head + Vector2(side * h * 0.08, -h * 0.02), h * 0.035, _EYE_COLOR)
