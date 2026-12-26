class_name RoutineEvent
extends RefCounted
## Um acontecimento da folga. `_plan` monta os papéis de uma vez; daí em diante é só contar quadros.

## Nulo nos que não são sorteados: a faxina e quem chega.
var data: BaseEventData
var ticks: int = 0
var now: int = 0
var roles: Array[RoutineRole] = []
## Tira gente da sala: conta no limite de lugares vagos.
var takes_out: bool = false
## O pedaço do chão onde ele acontece, para outro não cair em cima.
var place: Vector3 = Vector3.INF

var _routine: BaseRoutine
## O que tocar, dizer ou soltar em cada quadro: listas de Callable.
var _cues: Dictionary[int, Array] = {}
var _gates: Array[Dictionary] = []
var _leaving: Array[RoutineRole] = []
var _held: int = 0
var _is_waiting: bool = false


## Falso se não havia ninguém, ou lugar, para a cena.
func start(routine: BaseRoutine, source: BaseEventData = null) -> bool:
	_routine = routine
	data = source
	if not _plan():
		for role: RoutineRole in roles:
			role.patron.leave_event()
		return false
	_close_lift()
	for role: RoutineRole in roles:
		ticks = maxi(ticks, role.time)
	return true


## Um quadro das regras. Verdadeiro quando acabou.
func step() -> bool:
	if _held > 0:
		_held -= 1
		return false
	_is_waiting = _is_gate_busy()
	if _is_waiting:
		return false
	for cue: Callable in _cues.get(now, []):
		cue.call()
	for role: RoutineRole in roles:
		if now >= role.time:
			_let_go(role)
	now += 1
	return now > ticks


## A casa brinda: quem estava só andando ou parado para e brinda junto. Luta e enjoo não param.
func pause(length: int) -> void:
	for role: RoutineRole in roles:
		var act: RoleAct = role.act_at(now)
		if act and not act.can_pause:
			return
	_held = maxi(_held, length)


func is_seen() -> bool:
	for role: RoutineRole in roles:
		if role.patron.on_screen and not role.is_done:
			return true
	return false


func show(part: float, delta: float, people: PackedVector3Array) -> void:
	for role: RoutineRole in roles:
		if role.is_done:
			continue
		var instead: String = ""
		if _held > 0 and role.act_at(now):
			instead = "sit_cheer" if role.act_at(now).clip.begins_with("sit_") else "cheer"
		elif _is_waiting:
			instead = "stand"
		role.show(float(now) if instead else maxf(now - 1 + part, 0.0), delta, people, instead)


## Os pés de quem abre porta neste quadro.
func openers() -> PackedVector3Array:
	var found: PackedVector3Array = []
	for role: RoutineRole in roles:
		var act: RoleAct = null if role.is_done else role.act_at(now)
		if act and act.opens_doors:
			found.append(role.place_at(now))
	return found


## Monta a cena. Quem herda escreve aqui.
func _plan() -> bool:
	return false


func _let_go(role: RoutineRole) -> void:
	if role.is_done:
		return
	role.is_done = true
	role.patron.leave_event()


## Quem entra na cena já fica ocupado: ninguém é escolhido para dois papéis.
func _role(who: Patron) -> RoutineRole:
	who.join_event()
	var role: RoutineRole = RoutineRole.new(who, _routine.ways)
	roles.append(role)
	return role


## Dois vizinhos ao acaso, a menos de `near` metros. Só entra no sorteio quem tem par.
func _neighbours(near: float, fits: Callable = Callable()) -> Array[Patron]:
	var free: Array[Patron] = _routine.idle(fits)
	var pairs: Array[Array] = []
	for i: int in free.size():
		for k: int in range(i + 1, free.size()):
			if free[i].global_position.distance_to(free[k].global_position) < near:
				pairs.append([free[i], free[k]])
	if pairs.is_empty():
		return []
	var found: Array[Patron] = []
	found.assign(pairs[_routine.rng.randi_range(0, pairs.size() - 1)])
	if _routine.rng.randf() < 0.5:
		found.reverse()
	return found


func _cue(tick: int, call: Callable) -> void:
	_cues.get_or_add(tick, []).append(call)


## Som de alguém, vindo de onde ele estiver.
func _sound(tick: int, who: Patron, kind: StringName, volume: float) -> void:
	_cue(tick, func() -> void: _routine.stage.sound(who.body_point(), kind, volume))


func _say(tick: int, who: Patron, icon: StringName, seconds: float) -> void:
	_cue(tick, func() -> void: _routine.stage.say(who, icon, seconds))


## A cena espera neste quadro enquanto alguém estiver a menos de `radius` de `point`.
func _gate(tick: int, point: Vector3, radius: float) -> void:
	_gates.append({"tick": tick, "point": point, "radius": radius})


func _is_gate_busy() -> bool:
	for gate: Dictionary in _gates:
		if gate["tick"] != now:
			continue
		for who: Vector3 in _routine.feet():
			if who.distance_to(gate["point"]) < gate["radius"]:
				return true
	return false


func _speed() -> float:
	return _routine.rules.walk_speed


## Larga o copo e desce do banco, para o lado de `goal`.
func _rise(role: RoutineRole, goal: Vector3) -> void:
	_cue(role.time, func() -> void: role.patron.set_hands(false))
	role.leave_seat(goal)


## Todos esperam o último chegar.
func _meet(together: Array[RoutineRole], clip: String = "stand") -> int:
	var last: int = 0
	for role: RoutineRole in together:
		last = maxi(last, role.time)
	for role: RoutineRole in together:
		role.wait_until(last, clip)
	return last


## Vai até o elevador e entra. A porta só fecha quando todos os que saem desta cena entraram.
func _go_out(role: RoutineRole) -> void:
	takes_out = true
	var cab: Vector3 = _routine.next_cab()
	role.walk_to(_routine.front_of(cab), "walk", _speed())
	role.walk_along([role.at, cab], "walk", _speed())
	role.face(PI)
	_leaving.append(role)


func _close_lift() -> void:
	if _leaving.is_empty():
		return
	var from: int = _meet(_leaving)
	_gate(from + 40, _routine.elevator(), BaseRoutine.DOOR_REACH)
	for role: RoutineRole in _leaving:
		role.play("stand", 70).opens_doors = false
		_cue(role.time, func() -> void: _routine.vacate(role.patron))


## Depois da confusão: volta para o lugar ou vai embora, conforme a chance no arquivo de dados.
func _back_or_out(role: RoutineRole) -> void:
	var leaves: bool = _routine.rng.randf() * 100.0 < data.leaves_after_percent
	if leaves and _routine.can_go_out():
		_go_out(role)
	else:
		role.take_seat("walk", _speed())
