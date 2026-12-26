class_name WashEvent
extends RoutineEvent
## Vai ao banheiro, lava as mãos e volta.

const LAPS: int = 4


func _plan() -> bool:
	if not _routine.can_go_out():
		return false
	var who: Patron = _routine.pick(_routine.idle())
	if who == null:
		return false
	takes_out = true
	var sink: Vector3 = _routine.sink().global_position
	sink.y = 0.0
	var stand: Vector3 = _routine.ways.stand_by(sink + Vector3(0.62, 0.0, 0.0))
	var role: RoutineRole = _role(who)
	_rise(role, stand)
	role.walk_to(stand, "walk", _speed())
	role.face_point(sink)
	_sound(role.time + 10, who, &"base_tap", -16.0)
	role.play("wash", roundi(who.clip_seconds("wash") * RoleAct.TICKS) * LAPS)
	role.take_seat("walk", _speed())
	return true
