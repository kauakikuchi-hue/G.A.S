extends GutTest
## Os acontecimentos da folga dentro do clube de verdade.

const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const MINUTE: int = 3600

var _lobby: Lobby
var _routine: BaseRoutine


func before_each() -> void:
	GameTitle.shown = true
	_lobby = LOBBY.instantiate() as Lobby
	add_child_autofree(_lobby)
	_routine = (_lobby.get_node("Base") as HomeBase).routine
	# Quem anda o tempo é o teste.
	_routine.set_physics_process(false)
	_quiet(4)


func _quiet(number: int) -> void:
	_routine.use([] as Array[BaseEventData], _routine.rules, number)


func _all(number: int) -> void:
	_routine.use(BaseEventData.load_all(), _routine.rules, number)


func _data(id: StringName) -> BaseEventData:
	return (load("res://data/base_events/%s.tres" % id) as BaseEventData).duplicate()


func _run_for(ticks: int) -> void:
	for i: int in ticks:
		_routine.step()


## Corre até não sobrar nada acontecendo, no máximo cinco minutos.
func _run_out() -> int:
	for i: int in MINUTE * 5:
		if _routine.running.is_empty() and _routine.can_go_out() and _nobody_away():
			return i
		_routine.step()
	return -1


func _nobody_away() -> bool:
	return _patrons().all(func(who: Patron) -> bool: return not who.is_away)


func _patrons() -> Array[Patron]:
	var found: Array[Patron] = []
	for node: Node in _lobby.find_children("*", "Patron", true, false):
		found.append(node as Patron)
	return found


func test_cada_um_comeca_e_acaba() -> void:
	for data: BaseEventData in BaseEventData.load_all():
		# De primeira: ganhar o sorteio e não acontecer faria a chance do arquivo mentir.
		assert_true(_routine.start(data), "%s tem quem o faça" % data.id)
		assert_ne(_run_out(), -1, "%s acaba" % data.id)
		for who: Patron in _patrons():
			assert_false(who.is_busy, "%s solta o %s" % [data.id, who.tag])


func test_ninguem_faz_duas_coisas() -> void:
	_all(11)
	for i: int in 12 * MINUTE:
		_routine.step()
		if i % 30:
			continue
		var seen: Array[Patron] = []
		for event: RoutineEvent in _routine.running:
			for role: RoutineRole in event.roles:
				if role.is_done:
					continue
				assert_false(role.patron in seen, "%s em dois lugares" % role.patron.tag)
				seen.append(role.patron)
	assert_gt(_routine.tick, 0)


func test_briga_tem_gente_diferente_em_cada_papel() -> void:
	var with_third: int = 0
	for number: int in 24:
		_quiet(number)
		if not _routine.start(_data(&"fight")):
			continue
		var roles: Array[RoutineRole] = _routine.running[0].roles
		var seen: Array[Patron] = []
		for role: RoutineRole in roles:
			assert_false(role.patron in seen, "semente %d" % number)
			seen.append(role.patron)
		with_third += int(roles.size() == 3)
		_routine.running.clear()
		for who: Patron in seen:
			who.leave_event()
	assert_between(with_third, 3, 20, "às vezes alguém separa")


func test_os_dois_da_briga_vao_embora_no_mesmo_elevador() -> void:
	var data: BaseEventData = _data(&"fight")
	data.leaves_after_percent = 100.0
	for number: int in 4:
		_quiet(number)
		assert_true(_routine.start(data))
		var event: RoutineEvent = _routine.running[0]
		var pair: Array[Patron] = [event.roles[0].patron, event.roles[1].patron]
		for i: int in 3 * MINUTE:
			if not event in _routine.running:
				break
			_routine.step()
		assert_false(event in _routine.running, "semente %d: ninguém segura a porta" % number)
		assert_true(pair[0].is_away and pair[1].is_away)
		assert_ne(_run_out(), -1)


func test_quem_vai_embora_e_reposto_por_outro_numero() -> void:
	assert_true(_routine.start(_data(&"leave")))
	var who: Patron = _routine.running[0].roles[0].patron
	var old: String = who.tag
	while not who.is_away and _routine.tick < 2 * MINUTE:
		_routine.step()
	assert_true(who.is_away, "o lugar fica vago")
	assert_ne(_run_out(), -1)
	assert_false(who.is_away, "e volta a ter dono")
	assert_ne(who.tag, old, "outro número na placa")
	var home: Vector3 = who.seat_point()
	assert_almost_eq(who.body_point(), home, Vector3.ONE * 0.01, "sentado no lugar")


func test_barman_e_banda_nunca_saem() -> void:
	var fixed: Array[Patron] = []
	for who: Patron in _patrons():
		if who.plays() or who.activity == Patron.Activity.BARTEND:
			fixed.append(who)
	assert_eq(fixed.size(), 5)
	_all(3)
	for i: int in 10 * MINUTE:
		_routine.step()
		if i % 60 == 0:
			for who: Patron in fixed:
				assert_false(who.is_busy or who.is_away, who.tag)


func test_sala_nunca_esvazia() -> void:
	_all(21)
	var least: int = 99
	for i: int in 15 * MINUTE:
		_routine.step()
		var here: int = 0
		for who: Patron in _routine.idle():
			here += 1
		least = mini(least, here)
	assert_gte(least, 8, "sempre há gente sentada no bar")


func test_colisao_nao_muda() -> void:
	var before: String = _solids()
	_all(8)
	_run_for(6 * MINUTE)
	assert_eq(_solids(), before)
	for node: Node in _routine.find_children("*", "CollisionObject3D", true, false):
		fail_test("corpo sólido na rotina: " + node.name)


func _solids() -> String:
	var found: PackedStringArray = []
	for node: Node in _lobby.find_children("*", "CollisionShape3D", true, false):
		var shape: CollisionShape3D = node as CollisionShape3D
		if not shape.owner is AgentCube:
			found.append("%s %s" % [shape.global_transform, shape.disabled])
	return "\n".join(found)


func test_nada_da_run_muda() -> void:
	var player: AgentCube = _lobby.get_node("Player") as AgentCube
	var before: Array = [
		player.wallet.money, player.damageable.health, player.global_position, Session.buried
	]
	_all(9)
	_run_for(6 * MINUTE)
	var after: Array = [
		player.wallet.money, player.damageable.health, player.global_position, Session.buried
	]
	assert_eq(after, before)
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		assert_false(node is Patron, "figurante não entra na soma do estado")


## Som e respingo gastam o sorteio geral, como em todo o jogo. No online ele recomeça a cada quadro:
## basta a rotina andar depois de todo mundo para ninguém sentir a diferença.
func test_anda_depois_de_todo_mundo() -> void:
	for node: Node in _lobby.find_children("*", "", true, false):
		if node != _routine:
			assert_lt(node.process_physics_priority, _routine.process_physics_priority)


func test_duas_maquinas_veem_a_mesma_cena() -> void:
	var one: Array[String] = _story(15)
	var again: Array[String] = _story(15)
	assert_gt(one.size(), 4)
	assert_eq(one, again)


func _story(number: int) -> Array[String]:
	var lobby: Lobby = LOBBY.instantiate() as Lobby
	add_child(lobby)
	var routine: BaseRoutine = (lobby.get_node("Base") as HomeBase).routine
	routine.set_physics_process(false)
	routine.use(BaseEventData.load_all(), routine.rules, number)
	var lines: Array[String] = []
	routine.began.connect(
		func(id: StringName, tick: int) -> void:
			var last: RoutineEvent = routine.running[-1]
			lines.append("%s %d %s %s" % [id, tick, last.roles[0].patron.tag, last.ticks])
	)
	for i: int in 6 * MINUTE:
		routine.step()
	lobby.free()
	return lines


func test_titulo_e_menu_seguram_tudo() -> void:
	_routine.set_physics_process(true)
	var player: AgentCube = _lobby.get_node("Player") as AgentCube
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(5)
	assert_eq(_routine.tick, 0, "com o título aberto o tempo da folga não anda")
	player.process_mode = Node.PROCESS_MODE_INHERIT
	await wait_physics_frames(5)
	assert_gt(_routine.tick, 0)
	var now: int = _routine.tick
	get_tree().paused = true
	await wait_physics_frames(5)
	get_tree().paused = false
	assert_eq(_routine.tick, now, "com a loja ou o menu abertos também não")


func test_brinde_segura_quem_anda_e_nao_quem_briga() -> void:
	assert_true(_routine.start(_data(&"leave")))
	var event: RoutineEvent = _routine.running[0]
	while event.roles[0].act_at(event.now).clip != "walk":
		_routine.step()
	var now: int = event.now
	_patrons()[0].toasted.emit(0.0)
	for who: Patron in _patrons():
		who.cheer(2.0)
	_run_for(60)
	assert_eq(event.now, now, "parou para brindar")
	_run_for(90)
	assert_gt(event.now, now, "e seguiu")


func test_caminho_curtinho_tem_comeco_e_fim() -> void:
	var from: Vector3 = _routine.ways.stand_by(Vector3(0.0, 0.0, -3.0))
	var to: Vector3 = from + Vector3(0.06, 0.0, 0.04)
	assert_eq(_routine.ways.route(from, to), PackedVector3Array([from, to]))


func test_caminhos_nao_atravessam_movel() -> void:
	_all(30)
	var bad: Dictionary[String, int] = {}
	for i: int in 20 * MINUTE:
		_routine.step()
		if i % 12:
			continue
		for event: RoutineEvent in _routine.running:
			for role: RoutineRole in event.roles:
				var act: RoleAct = role.act_at(event.now)
				if role.is_done or act == null or act.path == null or not act.opens_doors:
					continue
				var at: Vector3 = role.place_at(event.now)
				if _is_by_elevator(at) or at.distance_to(role.patron.global_position) < 0.9:
					continue
				if _routine.ways.room_at(at) < 0.1:
					bad["%s %.1v" % [act.clip, at]] = 1
	assert_eq(bad.size(), 0, str(bad.keys().slice(0, 6)))


func _is_by_elevator(at: Vector3) -> bool:
	return at.distance_to(_routine.elevator()) < 2.0


func test_vomito_suja_e_alguem_limpa() -> void:
	assert_true(_routine.start(_data(&"vomit")))
	var most: int = 0
	var cleaned: Array[StringName] = []
	_routine.over.connect(func(id: StringName, _tick: int) -> void: cleaned.append(id))
	for i: int in 3 * MINUTE:
		_routine.step()
		most = maxi(most, _routine.chores.puddles.size())
	assert_eq(most, 1)
	assert_eq(_routine.chores.puddles.size(), 0, "o chão volta a ficar limpo")
	assert_true(BaseRoutine.CLEANING in cleaned)


func test_na_briga_da_para_ver_os_dois() -> void:
	assert_true(_routine.start(_data(&"fight")))
	var pair: Array[RoutineRole] = _routine.running[0].roles.slice(0, 2)
	var seen: int = 0
	for tick: int in pair[0].time:
		var one: RoleAct = pair[0].act_at(tick)
		var other: RoleAct = pair[1].act_at(tick)
		if not one or not other or not one.clip in ["argue_point", "punch_l", "hit_r", "duck"]:
			continue
		if other.path:
			continue
		seen += 1
		var gap: float = pair[0].place_at(tick).distance_to(pair[1].place_at(tick))
		assert_between(gap, 0.6, 1.4, "os capacetes não viram um só, quadro %d" % tick)
		for role: RoutineRole in pair:
			var ahead: Vector3 = RoutineRole.ahead(role.act_at(tick).yaw_stop)
			assert_gt(ahead.dot(Walkways.CAMERA_SIDE), 0.0, "ninguém luta de costas para a câmera")
	assert_gt(seen, 200)


func test_briga_para_a_banda_e_ela_volta() -> void:
	assert_true(_routine.start(_data(&"fight")))
	var sax: Patron = _lobby.get_node("Patrons/Saxophonist") as Patron
	for i: int in 2 * MINUTE:
		if _routine.stage.is_hushed():
			break
		_routine.step()
	assert_true(_routine.stage.is_hushed())
	assert_true(sax.is_hushed)
	_routine.stage._process(20.0)
	assert_false(sax.is_hushed, "a banda volta a tocar")
