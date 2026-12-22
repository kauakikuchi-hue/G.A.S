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
	assert_eq(f.after_mission(true, 0), "E")
	assert_eq(f.after_mission(true, 2), "E", "F só pede terminar")
	assert_eq(f.after_mission(false, 0), "F")
	var e: GradeData = _table.of_tag("3E")
	assert_eq(e.after_mission(true, 1), "E", "baixa segura no E")
	assert_eq(e.after_mission(true, 0), "D")
	var d: GradeData = _table.of_tag("3D")
	assert_eq(d.after_mission(true, 0), "D", "D ainda não sobe")
	assert_eq(d.goal(), "")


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
	var expected: int = (
		WaveData.count_at(data.grunts, 3)
		+ WaveData.count_at(data.chargers, 3)
		+ WaveData.count_at(data.brutes, 3)
	)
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
	await wait_seconds(Lobby.PROMOTION_DELAY + 0.2)
	assert_eq(player.tag, "1E")
	assert_eq((lobby.get_node("Hud/Team") as Label).text, "EQUIPE E")
