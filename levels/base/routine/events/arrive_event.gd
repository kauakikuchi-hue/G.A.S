class_name ArriveEvent
extends RoutineEvent
## Outro agente chega pelo elevador, anda até o lugar vago e senta.

var _seat: Patron


func aim(seat: Patron) -> ArriveEvent:
	_seat = seat
	return self


func _plan() -> bool:
	_seat.become(_routine.new_tag(_seat.tag))
	var role: RoutineRole = _role(_seat)
	role.at = _routine.next_cab()
	role.yaw = PI
	# Só aparece com a porta fechada na frente dele.
	_gate(0, _routine.elevator(), BaseRoutine.DOOR_REACH)
	_cue(0, _appear)
	role.play("stand", 6).opens_doors = false
	role.play("stand", 24)
	role.walk_along([role.at, _routine.front_of(role.at)], "walk", _speed())
	role.take_seat("walk", _speed())
	return true


func _appear() -> void:
	_seat.set_hands(false)
	_seat.is_away = false
