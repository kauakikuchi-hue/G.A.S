class_name ToastEvent
extends RoutineEvent
## Dois da mesma mesa batem os copos.

const NEAR: float = 2.0
const CLINK: int = 48


func _plan() -> bool:
	var drinks: Callable = func(who: Patron) -> bool:
		return who.seated and who.activity == Patron.Activity.DRINK
	var mates: Array[Patron] = _neighbours(NEAR, drinks)
	if mates.is_empty():
		return false
	var one: Patron = mates[0]
	var other: Patron = mates[1]
	var pair: Array[RoutineRole] = [_role(one), _role(other)]
	for role: RoutineRole in pair:
		role.swivel(RoutineRole.yaw_to(_middle(one, other) - role.patron.global_position))
	var from: int = _meet(pair, "sit_listen")
	_say(from, one, &"mug", 1.8)
	_sound(from + CLINK, one, &"base_toast", -14.0)
	for role: RoutineRole in pair:
		role.play("sit_toast")
		role.swivel(role.patron.global_rotation.y)
	return true


func _middle(one: Patron, other: Patron) -> Vector3:
	return (one.global_position + other.global_position) * 0.5
