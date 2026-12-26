class_name FightEvent
extends RoutineEvent
## Dois vizinhos discutem do nada, levantam e saem na porrada. O bar inteiro vira para olhar e a
## banda para. Acaba num direto no queixo, ou com um colega no meio.

const NEAR: float = 2.7
## Do meio da briga a cada um, em metros: o capacete tem 0,72 de largura, e os dois não se tocam.
const HALF: float = 0.43
## Quanto cada um abre o corpo para a câmera, como ator para a plateia: falando e lutando.
const OPEN_TALK: float = 0.7
const OPEN_FIGHT: float = 0.32
## O passo à frente do golpe, em metros, e em que quadros ele sai, chega, espera e volta.
const LUNGE: float = 0.2
const LUNGE_TICKS: Vector4 = Vector4(8.0, 15.0, 24.0, 40.0)
const SHOVED: float = 0.5
## Quantos lugares compara, até que distância da mesa, e os giros que ainda deixam ver de lado.
const RINGS: int = 14
const FARTHEST: float = 6.5
const TURNS: Array[float] = [0.0, 0.35, -0.35]
## A direção que, na tela, vai de um lado ao outro: a briga é vista de perfil.
const ACROSS: Vector3 = Vector3(0.7071, 0.0, -0.7071)
const SPLIT_CHANCE: float = 0.4
const PUNCH_TICK: int = 15
const PUNCH_DB: float = -11.0

var _axis: Vector3 = ACROSS


func _plan() -> bool:
	var pair: Array[Patron] = _neighbours(NEAR)
	if pair.is_empty() or not _find_ring(pair[0], pair[1]):
		return false
	var a: RoutineRole = _role(pair[0])
	var b: RoutineRole = _role(pair[1])
	_quarrel(a, b)
	_stand_up(a, b)
	_shout(a, b)
	_brawl(a, b)
	var third: Patron = _routine.pick(_routine.idle(_routine.in_bar))
	if third and _routine.rng.randf() < SPLIT_CHANCE:
		_split(a, b, _role(third))
	else:
		_knock_out(a, b)
	return true


## "Vem aqui fora": o pedaço aberto mais perto em que os dois cabem de perfil para a câmera.
func _find_ring(one: Patron, other: Patron) -> bool:
	var middle: Vector3 = (one.global_position + other.global_position) * 0.5
	var least: float = INF
	for i: int in RINGS:
		var spot: Vector3 = _routine.free_spot(middle, 0.9, FARTHEST, 0.7)
		if not spot.is_finite():
			break
		for turn: float in TURNS:
			var way: Vector3 = ACROSS.rotated(Vector3.UP, turn)
			var room: float = minf(
				_routine.ways.room_at(spot + way * 0.95), _routine.ways.room_at(spot - way * 0.95)
			)
			var cost: float = maxf(0.45 - room, 0.0) * 14.0 + absf(turn) * 1.2
			cost += spot.distance_to(middle) * 0.18
			for side: float in [-0.95, 0.95]:
				cost += 0.0 if _routine.ways.is_seen(spot + way * side) else 1.2
			if cost < least:
				least = cost
				_axis = way
				place = spot
	return place.is_finite()


func _quarrel(a: RoutineRole, b: RoutineRole) -> void:
	var middle: Vector3 = (a.at + b.at) * 0.5
	for role: RoutineRole in [a, b]:
		if role.patron.seated:
			role.swivel(RoutineRole.yaw_to(middle - role.at))
		else:
			role.face_point(middle)
	_meet([a, b], "sit_listen" if a.patron.seated else "stand")
	for turn: int in 3:
		var speaker: RoutineRole = a if turn % 2 == 0 else b
		var hearer: RoutineRole = b if turn % 2 == 0 else a
		var icon: StringName = [&"bang", &"angry", &"bolt"][turn]
		_talk(speaker, icon, 100)
		speaker.play("sit_argue" if speaker.patron.seated else "argue_point", 100)
		hearer.play("sit_shrug" if hearer.patron.seated else "stand", 100)


func _stand_up(a: RoutineRole, b: RoutineRole) -> void:
	# Cada um fica do lado de onde vem, para os caminhos não se cruzarem.
	var side: float = 1.0 if (a.at - b.at).dot(_axis) >= 0.0 else -1.0
	for role: RoutineRole in [a, b]:
		var corner: Vector3 = place + _axis * HALF * side
		_rise(role, corner)
		role.walk_to(corner, "walk", _speed() * 1.15)
		_open_to(role, OPEN_TALK)
		side = -side
	var from: int = _meet([a, b])
	var at: Vector3 = place
	_cue(from, func() -> void: _all_look(at, 7.0))


func _shout(a: RoutineRole, b: RoutineRole) -> void:
	_talk(a, &"angry", 100)
	a.play("argue_point", 100)
	b.play("stand", 100)
	_talk(b, &"bolt", 100)
	b.play("argue_yell", 100)
	a.play("argue_point", 100)


func _brawl(a: RoutineRole, b: RoutineRole) -> void:
	var at: Vector3 = place
	for role: RoutineRole in [a, b]:
		_open_to(role, OPEN_FIGHT)
	_meet([a, b])
	_sound(a.time + 14, a.patron, &"base_shove", -13.0)
	_strike(a, "shove")
	var home: Vector3 = b.at
	b.shift("shoved", home + (home - place).normalized() * SHOVED, Vector2(14.0, 38.0))
	_meet([a, b])
	b.walk_along([b.at, home], "walk", _speed())
	_open_to(b, OPEN_FIGHT)
	_meet([a, b])
	# O primeiro soco cala a banda.
	_cue(b.time + PUNCH_TICK, func() -> void: _hush(at))
	_punch(b, a, "punch_r", "hit_r")
	_punch(a, b, "punch_l", "hit_l")
	_strike(b, "swing")
	a.play("duck")
	_sound(b.time - 40, b.patron, &"base_whiff", -15.0)
	_meet([a, b])


func _punch(from: RoutineRole, to: RoutineRole, throws: String, takes: String) -> void:
	_sound(from.time + PUNCH_TICK, to.patron, &"base_punch", PUNCH_DB)
	_strike(from, throws)
	to.play(takes)
	_meet([from, to])


## Golpe com um passo à frente e a volta ao lugar.
func _strike(from: RoutineRole, clip: String) -> void:
	var act: RoleAct = from.play(clip)
	act.lunge = (place - from.at).normalized() * LUNGE
	act.lunge_ticks = LUNGE_TICKS


## De frente para o outro, com o corpo aberto para a câmera.
func _open_to(role: RoutineRole, open: float) -> void:
	var way: Vector3 = (place - role.at).normalized()
	role.face(RoutineRole.yaw_to(way * cos(open) + Walkways.CAMERA_SIDE * sin(open)))


func _knock_out(a: RoutineRole, b: RoutineRole) -> void:
	_sound(a.time + 18, b.patron, &"base_punch", PUNCH_DB + 2.0)
	_strike(a, "uppercut")
	var back: Vector3 = b.at - RoutineRole.ahead(b.yaw) * 0.45
	_cue(b.time + 42, func() -> void: _routine.stage.dust(back))
	_sound(b.time + 42, b.patron, &"base_fall", -9.0)
	b.play("knockdown")
	_say(b.time + 20, b.patron, &"dizzy", 3.0)
	b.play("lying")
	a.play("sore_hand")
	a.play("stand", 60)
	_back_or_out(a)
	b.play("get_up")
	b.play("wipe", 60)
	_back_or_out(b)


## O colega entra no meio com os braços abertos, os dois ainda xingam e cada um vai para um lado.
func _split(a: RoutineRole, b: RoutineRole, peace: RoutineRole) -> void:
	# Ele vem por trás e fica de frente para a câmera, com um de cada lado.
	var front: Vector3 = _axis.rotated(Vector3.UP, PI * 0.5)
	if front.dot(Walkways.CAMERA_SIDE) < 0.0:
		front = -front
	var gate: Vector3 = _routine.ways.stand_by(place - front * 0.7)
	var probe: RoutineRole = RoutineRole.new(peace.patron, _routine.ways)
	probe.leave_seat(gate)
	probe.walk_to(gate, "walk", _speed() * 1.2)
	peace.wait_until(maxi(a.time - probe.time, 1), _waiting(peace.patron))
	_rise(peace, gate)
	peace.walk_to(gate, "walk", _speed() * 1.2)
	peace.face_point(place)
	var from: int = _meet([a, b, peace])
	for role: RoutineRole in [a, b]:
		role.shift("shoved", role.at - RoutineRole.ahead(role.yaw) * 0.36, Vector2(14.0, 38.0))
	peace.walk_along([peace.at, place], "walk", _speed())
	peace.face(RoutineRole.yaw_to(front))
	_meet([a, b, peace])
	_sound(from + 14, peace.patron, &"base_shove", -13.0)
	_talk(a, &"angry", 160)
	a.play("argue_point", 200)
	b.play("argue_yell", 200)
	peace.play("hold_apart", 252)
	_back_or_out(a)
	b.play("stand", 50)
	_back_or_out(b)
	peace.take_seat("walk", _speed())


func _waiting(who: Patron) -> String:
	return "sit_watch" if who.seated else "stand"


func _talk(role: RoutineRole, icon: StringName, length: int) -> void:
	_say(role.time + 6, role.patron, icon, length / RoleAct.TICKS)
	_sound(role.time + 6, role.patron, &"base_wah", -14.0)


func _all_look(at: Vector3, seconds: float) -> void:
	for who: Patron in _routine.idle(_routine.in_bar):
		who.watch(at, seconds)


func _hush(at: Vector3) -> void:
	_routine.stage.hush(9.0)
	_all_look(at, 10.0)
