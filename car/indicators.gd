@tool
extends RefCounted
## Stan kierunkowskazów: włączony może być tylko jeden, ponowne naciśnięcie go wyłącza.

signal changed(left: bool, right: bool)

## Taki skręt w stronę kierunkowskazu uzbraja samoczynne wyłączenie...
const _ARM_STEER := 0.25
## ...które następuje, gdy kierownica wróci tak blisko środka.
const _CANCEL_STEER := 0.05

var left: bool = false
var right: bool = false

var _armed: bool = false

## steer w [-1, 1], +1 = w prawo.
func update_steering(steer: float) -> void:
	if not left and not right:
		return
	var toward: float = steer if right else -steer
	if toward >= _ARM_STEER:
		_armed = true
	elif _armed and toward <= _CANCEL_STEER:
		_set_state(false, false)

func toggle_left() -> void:
	_set_state(not left, false)

func toggle_right() -> void:
	_set_state(false, not right)

func _set_state(new_left: bool, new_right: bool) -> void:
	_armed = false
	left = new_left
	right = new_right
	changed.emit(left, right)
