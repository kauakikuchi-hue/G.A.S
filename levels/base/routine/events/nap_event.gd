class_name NapEvent
extends RoutineEvent
## Dorme na mesa, ronca e acorda assustado.

const LAPS: Vector2i = Vector2i(6, 11)


func _plan() -> bool:
	var fits: Callable = func(who: Patron) -> bool: return who.seated and who.seat_lift == 0.0
	var who: Patron = _routine.pick(_routine.idle(fits))
	if who == null:
		return false
	var role: RoutineRole = _role(who)
	role.play("sit_woozy", 144)
	_cue(role.time, func() -> void: who.set_hands(false))
	for i: int in _routine.rng.randi_range(LAPS.x, LAPS.y):
		_say(role.time + 40, who, &"sleep", 3.4)
		_sound(role.time + 50, who, &"base_snore", -17.0)
		role.play("sit_sleep")
	_say(role.time, who, &"bang", 0.9)
	role.play("sit_wake")
	return true
