class_name LeaveEvent
extends RoutineEvent
## Alguém levanta e simplesmente vai embora.

const SALUTE_CHANCE: float = 0.4


func _plan() -> bool:
	if not _routine.can_go_out():
		return false
	var who: Patron = _routine.pick(_routine.idle())
	if who == null:
		return false
	var role: RoutineRole = _role(who)
	_rise(role, _routine.elevator())
	if _routine.rng.randf() < SALUTE_CHANCE:
		role.face(who.global_rotation.y)
		role.play("salute")
	_go_out(role)
	return true
