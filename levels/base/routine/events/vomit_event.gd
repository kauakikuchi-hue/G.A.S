class_name VomitEvent
extends RoutineEvent
## Um bebe demais: vira o copo, fica tonto, levanta cambaleando e não chega ao banheiro.

## Quadros do clipe em que sai o jato (HEAVES, em art_source/clube/anim_rotina.py).
const HEAVES: Array[int] = [58, 92, 122]
## Do pé ao meio da poça, em metros.
const REACH: float = 0.62
const DIRECTIONS: int = 8

var _puddle: Puddle


func _plan() -> bool:
	var drinks: Callable = func(who: Patron) -> bool:
		return who.seated and who.activity == Patron.Activity.DRINK
	var who: Patron = _routine.pick(_routine.idle(drinks))
	if who == null:
		return false
	place = _routine.free_spot(who.global_position, 1.6, 4.2, 0.7)
	if not place.is_finite():
		return false
	var role: RoutineRole = _role(who)
	_drink(role)
	_rise(role, place)
	_say(role.time, who, &"dizzy", 3.0)
	role.walk_to(place, "stagger", _routine.rules.drunk_speed)
	role.play("sway")
	role.face(_clear_side(role), "sway")
	_heave(role)
	role.play("wipe")
	role.play("stand", 40)
	_watchers(role)
	_back_or_out(role)
	return true


func _drink(role: RoutineRole) -> void:
	_sound(role.time + 40, role.patron, &"base_gulp", -12.0)
	role.play("sit_gulp")
	_say(role.time, role.patron, &"dizzy", 4.0)
	_sound(role.time + 30, role.patron, &"base_burp", -13.0)
	role.play("sit_woozy", 288)


func _heave(role: RoutineRole) -> void:
	var who: Patron = role.patron
	var spot: Vector3 = role.at + RoutineRole.ahead(role.yaw) * REACH
	_cue(role.time + HEAVES[0], func() -> void: _puddle = _routine.chores.spill(spot))
	for i: int in HEAVES.size():
		var at: int = role.time + HEAVES[i]
		var part: float = [0.55, 0.8, 1.0][i]
		_sound(at - 8, who, &"base_retch", -10.0)
		_cue(at, func() -> void: _routine.stage.spew(who))
		_cue(at + 14, func() -> void: _puddle.spread_to(part))
		_sound(at + 14, who, &"base_splat", -13.0)
	role.play("vomit")
	var later: int = role.time + EventDraw.ticks_of(_routine.rules.clean_after_seconds)
	_cue(later, func() -> void: _routine.chores.clean(_puddle))


## Vira para o lado livre que pede menos giro: ninguém passa mal em cima da mesa dos outros.
func _clear_side(role: RoutineRole) -> float:
	var best: float = role.yaw
	var least: float = INF
	for i: int in DIRECTIONS:
		var way: float = role.yaw + TAU * i / DIRECTIONS
		var spot: Vector3 = role.at + RoutineRole.ahead(way) * REACH
		var room: float = _routine.ways.room_at(spot)
		var cost: float = absf(angle_difference(role.yaw, way)) + maxf(0.6 - room, 0.0) * 9.0
		if not _routine.ways.is_seen(spot):
			cost += 6.0
		if cost < least:
			least = cost
			best = way
	return best


func _watchers(role: RoutineRole) -> void:
	var at: Vector3 = role.at
	_cue(
		role.time - 150,
		func() -> void:
			for who: Patron in _routine.idle(_routine.in_bar):
				if who.global_position.distance_to(at) < 4.0:
					who.watch(at, 3.5)
	)
