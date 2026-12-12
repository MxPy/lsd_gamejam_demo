@tool
extends RefCounted
## Stan kierunkowskazów: włączony może być tylko jeden, ponowne naciśnięcie go wyłącza.

signal changed(left: bool, right: bool)

var left: bool = false
var right: bool = false

func toggle_left() -> void:
	_set_state(not left, false)

func toggle_right() -> void:
	_set_state(false, not right)

func _set_state(new_left: bool, new_right: bool) -> void:
	left = new_left
	right = new_right
	changed.emit(left, right)
