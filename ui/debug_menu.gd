extends PanelContainer
## Panel debug z dokładnymi wartościami, przełączany akcją debug_toggle (F1).

const Gearbox := preload("res://car/gearbox.gd")

var _label := Label.new()

func _ready() -> void:
	add_child(_label)
	hide()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"debug_toggle"):
		visible = not visible

func show_values(speed_kmh: float, rpm: float, gear: int, clutch: bool, wheel_degrees: float) -> void:
	_label.text = "bieg: %s\nsprzęgło: %s\nobroty: %d obr/min\nprędkość: %.1f km/h\nkierownica: %d°" % [
		Gearbox.label(gear),
		"wciśnięte" if clutch else "puszczone",
		roundi(rpm),
		speed_kmh,
		roundi(wheel_degrees),
	]
