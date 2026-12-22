extends GutTest
## Subida de grau: regra, pagamento, missão mais forte e promoção no clube.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _table: GradeTable = load("res://data/grades.tres")


func after_each() -> void:
	Session.clear()


func _agent(tag: String) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.tag = tag
	add_child_autofree(agent)
	return agent


func test_regra_de_cada_grau() -> void:
	var f: GradeData = _table.of_tag("3F")
	assert_true(f.passed(true, 2), "F só pede terminar")
	assert_false(f.passed(false, 0))
	assert_eq(f.after_mission(true), "E")
	assert_eq(f.after_mission(false), "F")
	var e: GradeData = _table.of_tag("3E")
	assert_false(e.passed(true, 1), "baixa segura no E")
	assert_true(e.passed(true, 0))
	var c: GradeData = _table.of_tag("3C")
	assert_false(c.passed(true, 0, 0, 1), "faltou refém")
	assert_eq(c.after_mission(true, 1), "C", "pede duas seguidas")
	assert_eq(c.after_mission(true, 2), "B")
	assert_false(_table.of_tag("3B").passed(true, 0, 4, 3), "quedas demais")
	assert_eq(_table.of_tag("3A").goal(), "", "o topo")


func test_missao_que_falha_zera_a_sequencia() -> void:
	var agent: AgentCube = _agent("1C")
	Session.finish_mission(agent, true, 0, 0, 3)
	assert_eq(Session.streak(), 1)
	Session.finish_mission(agent, true, 1, 0, 3)
	assert_eq(Session.streak(), 0)
	Session.finish_mission(agent, true, 0, 0, 3)
	Session.finish_mission(agent, true, 0, 0, 3)
	assert_eq(agent.tag, "1B")


func test_cada_grau_tem_missao_com_tres_andares_e_heroi() -> void:
	for letter: String in ["F", "E", "D", "C", "B", "A"]:
		var mission: MissionData = MissionData.for_letter(letter)
		assert_true(letter in mission.letters)
		assert_eq(mission.floors.size(), 3)
		assert_eq(mission.floors[2].gate, "heroi")


func test_vencer_paga_e_promove_mantendo_o_numero() -> void:
	var agent: AgentCube = _agent("4F")
	Session.finish_mission(agent, true, 0)
	assert_eq(agent.tag, "4E")
	assert_eq(agent.wallet.money, _table.of_tag("4F").reward)
	assert_eq(Session.take_promotion(), "F")
	assert_eq(Session.take_promotion(), "", "mostra uma vez só")


func test_perder_nao_paga_nem_rebaixa() -> void:
	var agent: AgentCube = _agent("1E")
	Session.finish_mission(agent, false, 1)
	assert_eq(agent.tag, "1E")
	assert_eq(agent.wallet.money, 0)
	assert_eq(Session.take_promotion(), "")


func test_missao_do_e_e_mais_forte_e_o_aliado_e_da_equipe() -> void:
	var agent: AgentCube = _agent("2E")
	Session.store(agent)
	var room: Node = (load("res://levels/test_room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	await wait_until(func() -> bool: return director.alive_count() > 0, 3.0)
	assert_eq(director.wave, 1)
	var data: WaveData = director.data
	var expected: int = data.total_at(3)
	assert_eq(director.alive_count(), expected, "onda 1 do E = onda 3 da tabela")
	var tags: Array = (room.get_node("Squad") as Squad).members.map(
		func(a: AgentCube) -> String: return a.tag
	)
	tags.sort()
	assert_eq(tags, ["1E", "2E", "3E", "4E", "5E"])


func test_clube_mostra_a_placa_antiga_e_depois_promove() -> void:
	var agent: AgentCube = _agent("1F")
	Session.finish_mission(agent, true, 0)
	Session.store(agent)
	var lobby: Lobby = (load(Session.LOBBY) as PackedScene).instantiate()
	add_child_autofree(lobby)
	var player: AgentCube = lobby.get_node("Player")
	assert_eq(player.tag, "1F")
	await wait_physics_frames(Lobby.PROMOTION_DELAY + 10)
	assert_eq(player.tag, "1E")
	assert_eq((lobby.get_node("Hud/Team") as Label).text, "EQUIPE E")


func test_missao_facil_perdoa_mais_dano() -> void:
	var last: float = 0.0
	for grade: GradeData in _table.grades:
		assert_gt(grade.damage_taken, last)
		last = grade.damage_taken
	var agent: AgentCube = AGENT.instantiate()
	add_child_autofree(agent)
	var hit: AttackData = AttackData.new()
	hit.damage = 20.0
	agent.damageable.toughness = 0.5
	var before: float = agent.damageable.health
	agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_almost_eq(before - agent.damageable.health, 10.0, 0.01)
