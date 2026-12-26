class_name DanceEvent
extends RoutineEvent
## Um ou dois levantam e dançam na frente do palco.

const FLOOR: Vector3 = Vector3(3.8, 0.0, -3.15)
const WIDE: float = 3.0
const GAP: float = 0.62
const TRIES: int = 12
const LAPS: Vector2i = Vector2i(8, 14)
const STEPS: Array[String] = ["dance", "twist"]


func _plan() -> bool:
	if _routine.stage.is_hushed():
		return false
	var spot: Vector3 = _find_floor()
	if not spot.is_finite():
		return false
	var who: Patron = _routine.pick(_routine.idle())
	if who == null:
		return false
	place = spot
	var dancers: Array[RoutineRole] = [_role(who)]
	var mate: Patron = _routine.pick(_routine.idle(func(p: Patron) -> bool: return p != who))
	if mate and _routine.rng.randf() < 0.6:
		dancers.append(_role(mate))
	for i: int in dancers.size():
		var side: float = 0.0 if dancers.size() == 1 else (i * 2 - 1) * GAP
		var stand: Vector3 = spot + Vector3(side, 0.0, 0.0)
		_rise(dancers[i], stand)
		dancers[i].walk_to(stand, "walk", _speed())
		# De lado um para o outro, meio de frente para a sala.
		dancers[i].face(PI + side * 1.3)
	_meet(dancers)
	_dance(dancers)
	return true


func _find_floor() -> Vector3:
	for i: int in TRIES:
		var spot: Vector3 = FLOOR + Vector3(_routine.rng.randf_range(-WIDE, WIDE), 0.0, 0.0)
		if _routine.is_free(spot, 0.4):
			return spot
	return Vector3.INF


func _dance(dancers: Array[RoutineRole]) -> void:
	var laps: int = _routine.rng.randi_range(LAPS.x, LAPS.y)
	for i: int in dancers.size():
		var role: RoutineRole = dancers[i]
		_say(role.time + 20, role.patron, &"note", 3.0)
		for part: int in 2:
			var step: String = STEPS[(i + part) % STEPS.size()]
			var lap: int = roundi(role.patron.clip_seconds(step) * RoleAct.TICKS)
			role.play(step, lap * ceili(laps / 2.0))
		role.take_seat("walk", _speed())
