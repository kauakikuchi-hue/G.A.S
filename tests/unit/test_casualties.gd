extends GutTest
## O formulário de baixa: a ficha de cada morto, os três carimbos e o Memorial.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const SQUAD_ROOM: PackedScene = preload("res://levels/test_room.tscn")
const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _squad: Squad


func before_each() -> void:
	Session.clear()


func after_each() -> void:
	Session.clear()
	Party.clear()
	ShopScreen.is_open = false
	get_tree().paused = false
	PathGrid.current = null


func _room() -> void:
	var room: Node = SQUAD_ROOM.instantiate()
	add_child_autofree(room)
	room.get_node("WaveDirector").process_mode = Node.PROCESS_MODE_DISABLED
	_squad = room.get_node("Squad")
	for agent: AgentCube in _squad.members:
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
		agent.global_position = Vector3(agent.number() * 3.0 - 9.0, agent.global_position.y, 0.0)
	await wait_physics_frames(2)


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _hit(agent: AgentCube, attack: AttackData = null, by: Node3D = null) -> void:
	var blow: AttackData = (attack if attack else AttackData.new()).duplicate() as AttackData
	blow.damage = 9999.0
	agent.damageable.take_hit(blow, Vector3.ZERO, Vector3.ZERO, 1.0, by)


func _lose(number: int) -> void:
	_hit(_member(number))
	_squad.clock_of(_member(number)).give_up()


func _grave(number: int, missions: int) -> Dictionary:
	return {
		"number": number,
		"letter": "F",
		"missions": missions,
		"cause": "Comido.",
		"path": "",
		"level": 0,
		"honored": false,
	}


func _lobby() -> Lobby:
	var lobby: Lobby = (load(Session.LOBBY) as PackedScene).instantiate()
	add_child_autofree(lobby)
	return lobby


func _desk(lobby: Lobby) -> CasualtyDesk:
	return lobby.find_children("*", "CasualtyDesk", true, false)[0] as CasualtyDesk


func _paper_on(lobby: Lobby) -> PaperScreen:
	return lobby.get_node_or_null("PaperScreen") as PaperScreen


func _press(screen: PaperScreen, index: int) -> void:
	screen._age = PaperScreen.WARM_FRAMES + 1
	screen.press(index)
	await wait_physics_frames(PaperScreen.STAMP_FRAMES + 3)


func test_a_ficha_diz_quem_quantas_missoes_e_de_que() -> void:
	await _room()
	Casualties.served[4] = 2
	_member(4).skills.learned.receive(SkillTree.load_tree().find(&"grenade"))
	_lose(4)
	Session.leave_mission(_squad.get_parent(), _squad.player, _squad, false)
	assert_eq(Casualties.pending.size(), 1)
	var grave: Dictionary = Casualties.pending[0]
	assert_eq(Casualties.line(grave), "4F, 3 missões. Comido.")
	assert_eq(grave["path"], "grenade")
	assert_eq(Casualties.dead_with(4), 1)
	assert_eq(Casualties.dead_with(1), 0)
	assert_false(Casualties.served.has(4), "quem entra começa do zero")
	assert_eq(Casualties.served[_squad.player.number()], 1, "quem voltou serviu mais uma")


func test_a_palavra_vem_de_quem_bateu() -> void:
	await _room()
	var victim: AgentCube = _member(4)
	var enemy: EnemyCube = preload("res://enemies/enemy_cube.tscn").instantiate()
	add_child_autofree(enemy)
	var shot: AttackData = load("res://data/attack_enemy_shot.tres")
	var bite: AttackData = load("res://data/attack_devourer_bite.tres")
	var poison: AttackData = load("res://data/attack_poison.tres")
	assert_eq(Casualties.word(shot, enemy, victim), "Tiro.")
	assert_eq(Casualties.word(bite, enemy, victim), "Engolido.")
	assert_eq(Casualties.word(AttackData.new(), enemy, victim), "Comido.")
	assert_eq(Casualties.word(poison, null, victim), "Gás.")
	assert_eq(Casualties.word(shot, _member(1), victim), "Amigo.")
	assert_eq(Casualties.word(shot, victim, victim), "Descuido.")
	assert_eq(Casualties.word(load("res://data/attack_hero_meteor.tres"), null, victim), "Meteoro.")


func test_pensao_tem_piso_por_missao_e_teto() -> void:
	assert_eq(Casualties.pension([_grave(1, 1)]), 45)
	assert_eq(Casualties.pension([_grave(1, 3)]), 75)
	assert_eq(Casualties.pension([_grave(1, 40)]), 120)
	assert_eq(Casualties.pension([_grave(1, 1), _grave(2, 40)], true), 82, "a metade da soma")


func test_papel_pendente_sobrevive_ao_arquivo() -> void:
	Casualties.graves = [_grave(2, 5), _grave(4, 3)]
	Casualties.pending = [Casualties.graves[1]]
	Casualties.vigil = true
	Casualties.served = {1: 7}
	var raw: Variant = JSON.parse_string(JSON.stringify(Casualties.pack()))
	Casualties.clear()
	Casualties.read(raw)
	assert_eq(Casualties.graves.size(), 2)
	assert_eq(Casualties.line(Casualties.pending[0]), "4F, 3 missões. Comido.")
	assert_true(Casualties.vigil)
	assert_eq(Casualties.served[1], 7)
	assert_eq(Casualties.dead_with(4), 1)
	Casualties.honor(Casualties.pending)
	assert_true(Casualties.graves[1]["honored"], "a pendente é a mesma ficha do quadro")


func test_run_antiga_e_lixo_nao_quebram() -> void:
	for raw: Variant in [null, {}, 3.0, "x", [], {"graves": 4, "pending": "a", "served": []}]:
		Casualties.read(raw)
		assert_eq(Casualties.graves.size(), 0)
		assert_eq(Casualties.pending.size(), 0)
		assert_false(Casualties.vigil)
	(
		Casualties
		. read(
			{
				"graves": [7, {"number": 9.0}, {"number": "4"}, {"number": 3.0, "missions": INF}],
				"pending": 50.0,
				"vigil": "sim",
				"served": {"2": 4.0, "8": 1.0, "3": "x"},
			}
		)
	)
	assert_eq(Casualties.graves.size(), 1, "só entra a que tem número de verdade")
	assert_eq(Casualties.pending.size(), 1)
	assert_eq(Casualties.graves[0]["missions"], 1)
	assert_eq(Casualties.path_of(Casualties.graves[0]), null)
	assert_false(Casualties.vigil)
	assert_eq(Casualties.served, {2: 4} as Dictionary[int, int])


func test_recruta_chega_com_o_nivel_do_morto_ou_um_ponto() -> void:
	var player: AgentCube = AGENT.instantiate()
	add_child_autofree(player)
	Session.store(player)
	var start: int = SkillTree.load_tree().start_points
	var grave: Dictionary = _grave(4, 3)
	grave["path"] = "grenade"
	Casualties.train(grave, player)
	assert_eq(Session.points_of(4), start, "o nível é de graça")
	player.become("4F")
	Session.restore_member(player)
	assert_eq(player.skills.learned.level(&"grenade"), 1)
	Casualties.train(_grave(5, 1), player)
	assert_eq(Session.points_of(5), start + 1, "morto sem nível deixa um ponto")
	# O recruta está na folha: o arquivo da run o leva.
	assert_true((Session.export_run()["members"] as Dictionary).has("5"))


func test_dois_no_memorial_nao_dao_duas_vigilias() -> void:
	await _room()
	Casualties.graves = [_grave(1, 1), _grave(2, 1)]
	Casualties.honor([Casualties.graves[0]])
	Casualties.honor([Casualties.graves[1]])
	_hit(_member(3))
	assert_eq(_squad.undertaker.held, _member(3))
	await wait_physics_frames(Casualties.DATA.rise_frames + 3)
	assert_false(_member(3).is_down(), "levantou sozinho")
	assert_false(_squad.is_lost(_member(3)))
	assert_false(Casualties.vigil)
	_hit(_member(4))
	await wait_physics_frames(Casualties.DATA.rise_frames + 3)
	assert_true(_member(4).is_down(), "a segunda queda espera o 5")


func test_sem_vigilia_ninguem_levanta() -> void:
	await _room()
	_hit(_member(3))
	await wait_physics_frames(Casualties.DATA.rise_frames + 3)
	assert_true(_member(3).is_down())


func test_equipe_toda_no_mesmo_quadro_deixa_o_primeiro_de_pe() -> void:
	await _room()
	Casualties.vigil = true
	watch_signals(_squad)
	for agent: AgentCube in _squad.members.duplicate():
		_hit(agent)
	assert_signal_not_emitted(_squad, "wiped")
	var first: AgentCube = _squad.members[0]
	assert_eq(_squad.undertaker.held, first)
	assert_eq(_squad.casualties(), Squad.SIZE - 1)
	await wait_physics_frames(Casualties.DATA.rise_frames + 3)
	assert_false(first.is_down())
	assert_false(Casualties.vigil)
	_hit(first)
	assert_signal_emitted(_squad, "wiped", "a segunda acaba a missão")


func test_o_medico_segurado_ainda_salva_quem_caiu_com_ele() -> void:
	await _room()
	Casualties.vigil = true
	_hit(_member(5))
	_hit(_member(2))
	assert_false(_squad.is_lost(_member(2)), "o 5 já volta")
	assert_true(_squad.clock_of(_member(2)).down)


func test_o_medico_que_chega_antes_nao_gasta_a_vigilia() -> void:
	await _room()
	Casualties.vigil = true
	_hit(_member(3))
	_squad.clock_of(_member(3)).down = false
	_member(3).get_up(0.4)
	await wait_physics_frames(3)
	assert_null(_squad.undertaker.held)
	assert_true(Casualties.vigil)


func test_a_vigilia_acaba_com_a_missao_seguinte() -> void:
	await _room()
	Casualties.vigil = true
	Session.leave_mission(_squad.get_parent(), _squad.player, _squad, true)
	assert_false(Casualties.vigil)
	assert_eq(Casualties.pending.size(), 0)


func test_reforco_no_lugar_tambem_gera_ficha() -> void:
	await _room()
	Casualties.served[2] = 4
	_lose(2)
	_member(3).skills.learned.receive(SkillTree.load_tree().find(&"base"))
	assert_true(SkillActions.reinforce(_member(3), _squad))
	assert_eq(Casualties.pending.size(), 1)
	assert_eq(Casualties.pending[0]["missions"], 5)
	_lose(2)
	Session.leave_mission(_squad.get_parent(), _squad.player, _squad, false)
	assert_eq(Casualties.pending.size(), 2, "o reforço tem a ficha dele")
	assert_eq(Casualties.pending[1]["missions"], 1)
	assert_eq(Casualties.dead_with(2), 2)


func test_equipe_toda_morta_e_um_papel_so() -> void:
	await _room()
	var own: int = _squad.player.number()
	for agent: AgentCube in _squad.members.duplicate():
		_hit(agent)
	Session.leave_mission(_squad.get_parent(), _squad.player, _squad, false)
	Session.store_squad(_squad)
	assert_eq(Casualties.pending.size(), Squad.SIZE, "cada morto uma ficha, uma vez")
	assert_true(Casualties.whole_team)
	Session.store(_squad.player)
	var lobby: Lobby = _lobby()
	# Ninguém voltou andando: a escolha já está na mesa.
	await wait_physics_frames(2)
	var screen: PaperScreen = _paper_on(lobby)
	assert_not_null(screen)
	assert_eq(screen.title, "BAIXA DA EQUIPE")
	assert_string_contains(screen.papers[0].effect, "O novo %d" % own)
	assert_eq(screen.papers[1].gain, "$ 112", "metade de cinco pensões de 45")
	await _press(screen, CasualtyDesk.MEMORIAL)
	assert_eq(Casualties.pending.size(), 0)
	assert_false(Casualties.whole_team)
	assert_true(Casualties.graves.all(func(g: Dictionary) -> bool: return g["honored"]))
	assert_true(Casualties.vigil)
	await wait_physics_frames(Casualties.DATA.first_wait)
	assert_null(_paper_on(lobby), "um papel só")


func test_a_base_abre_um_papel_por_morto_e_paga() -> void:
	var player: AgentCube = AGENT.instantiate()
	add_child_autofree(player)
	Session.store(player)
	Casualties.graves = [_grave(4, 3), _grave(2, 1)]
	Casualties.graves[1]["path"] = "pierce"
	Casualties.pending = Casualties.graves.duplicate()
	Session.buried = 2
	var lobby: Lobby = _lobby()
	await wait_physics_frames(3)
	assert_null(_paper_on(lobby), "com gente viva, primeiro se vê o clube")
	await wait_physics_frames(Casualties.DATA.first_wait)
	var screen: PaperScreen = _paper_on(lobby)
	assert_eq(screen.title, "BAIXA DO 4")
	assert_eq(screen.note, "4F, 3 missões. Comido.   1 de 2")
	assert_eq(screen.papers[0].head, "4F, 3 missões. Comido.")
	assert_eq(screen.papers[0].gain, "+1 ponto")
	assert_eq(screen.papers[1].gain, "$ 75")
	var before: int = player.wallet.money
	await _press(screen, CasualtyDesk.PENSION)
	assert_eq(player.wallet.money, before + 75)
	assert_eq(Casualties.pending.size(), 1, "o outro ainda espera")
	await wait_physics_frames(Casualties.DATA.next_wait + 3)
	screen = _paper_on(lobby)
	assert_string_contains(screen.note, "2 de 2")
	assert_eq(screen.papers[0].gain, "Longo alcance 1")
	await _press(screen, CasualtyDesk.RECRUIT)
	assert_eq(Session._members[2]["skills"].level(&"pierce"), 1)
	assert_eq(Casualties.pending.size(), 0)


func test_na_capa_do_jogo_o_papel_espera() -> void:
	Casualties.graves = [_grave(4, 3)]
	Casualties.pending = Casualties.graves.duplicate()
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(Casualties.DATA.first_wait + 5)
	assert_null(_paper_on(lobby))
	player.process_mode = Node.PROCESS_MODE_INHERIT
	await wait_physics_frames(Casualties.DATA.first_wait + 5)
	assert_not_null(_paper_on(lobby))


## A capa some aos poucos: a escolha da equipe inteira não abre embaixo dela.
func test_na_capa_a_escolha_da_equipe_espera_ela_sair() -> void:
	Casualties.graves = [_grave(4, 3), _grave(1, 1)]
	Casualties.pending = Casualties.graves.duplicate()
	Casualties.whole_team = true
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	player.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(5)
	player.process_mode = Node.PROCESS_MODE_INHERIT
	await wait_physics_frames(roundi(GameTitle.FADE * 60.0))
	assert_null(_paper_on(lobby), "a capa ainda está saindo")
	await wait_physics_frames(10)
	assert_not_null(_paper_on(lobby))


func test_o_memorial_le_as_ultimas_fichas_de_perto() -> void:
	for i: int in 7:
		Casualties.graves.append(_grave(i % 5 + 1, i + 1))
	Session.buried = 7
	var lobby: Lobby = _lobby()
	var board: Memorial = lobby.find_children("*", "Memorial", true, false)[0] as Memorial
	var texts: PackedStringArray = board._sheet.texts()
	assert_eq(texts.size(), Casualties.DATA.board_lines)
	assert_eq(texts[0], "2F, 7 missões. Comido.", "a mais nova em cima")
	assert_false(board._sheet.is_open())
	(lobby.get_node("Player") as AgentCube).global_position = board.spot.global_position
	await wait_process_frames(3)
	assert_true(board._sheet.is_open())
