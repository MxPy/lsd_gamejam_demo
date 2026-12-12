extends Control
## Kierownica: kształt zastępczy. Kokpit obraca ją przez rotation wokół środka.

const _RIM_WIDTH := 22.0
const _SPOKE_WIDTH := 16.0
const _HUB_RADIUS := 32.0
const _MARK_HALF_ANGLE := 0.07

const _RIM_COLOR := Color(0.05, 0.05, 0.06)
const _SPOKE_COLOR := Color(0.2, 0.2, 0.23)
const _MARK_COLOR := Color(0.85, 0.85, 0.85)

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
	draw_arc(center, radius, 0.0, TAU, 64, _RIM_COLOR, _RIM_WIDTH, true)
	# znacznik na górze wieńca, żeby było widać obrót
	draw_arc(center, radius, -PI / 2.0 - _MARK_HALF_ANGLE, -PI / 2.0 + _MARK_HALF_ANGLE, 8, _MARK_COLOR, _RIM_WIDTH)
