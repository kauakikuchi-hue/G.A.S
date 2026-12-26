class_name CleanEvent
extends RoutineEvent
## Um colega busca o esfregão, limpa o chão e guarda.

const STROKES: int = 5
const NEAR: float = 0.75

var _puddle: Puddle
var _mop: HeldMop


func aim(puddle: Puddle) -> CleanEvent:
	_puddle = puddle
	return self


func _plan() -> bool:
	var who: Patron = _routine.pick(_routine.idle())
	var mop: Node3D = _routine.chores.mop_near(_puddle.global_position)
	if who == null or mop == null:
		return false
	place = _puddle.global_position
	var closet: Vector3 = _routine.ways.stand_by(mop.global_position)
	var role: RoutineRole = _role(who)
	_routine.chores.reserve(mop)
	_rise(role, closet)
	role.walk_to(closet, "walk", _speed())
	role.face_point(mop.global_position)
	_cue(role.time + 10, func() -> void: _take(who, mop))
	role.play("stand", 20)
	_scrub(role)
	role.walk_to(closet, "walk_mop", _speed())
	role.face_point(mop.global_position)
	_cue(role.time + 10, func() -> void: _give_back(mop))
	role.play("stand", 24)
	role.take_seat("walk", _speed())
	return true


func _scrub(role: RoutineRole) -> void:
	var spot: Vector3 = _puddle.global_position
	spot.y = 0.0
	var side: Vector3 = _routine.ways.stand_by(spot + (role.at - spot).normalized() * NEAR)
	role.walk_to(side, "walk_mop", _speed())
	role.face_point(spot)
	var strokes: int = roundi(role.patron.clip_seconds("mop") * RoleAct.TICKS) * STROKES
	_cue(
		role.time + 30,
		func() -> void: _routine.chores.wipe(_puddle, (strokes - 30) / RoleAct.TICKS)
	)
	for i: int in STROKES:
		_sound(role.time + i * strokes / STROKES + 8, role.patron, &"base_mop", -15.0)
	role.play("mop", strokes)


func _take(who: Patron, mop: Node3D) -> void:
	mop.visible = false
	_mop = _routine.stage.give_mop(who)


func _give_back(mop: Node3D) -> void:
	_routine.chores.put_back(mop)
	if is_instance_valid(_mop):
		_mop.queue_free()
