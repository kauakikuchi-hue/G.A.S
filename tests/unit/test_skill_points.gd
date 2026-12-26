extends GutTest
## Pontos de habilidade: ganhar, gastar no barman e guardar por número.

const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const ROOM: PackedScene = preload("res://levels/test_room.tscn")

var _tree: SkillTree = SkillTree.load_tree()


func before_each() -> void:
	Session.clear()


func after_each() -> void:
	Session.clear()


func test_tres_caminhos_por_numero_com_textos() -> void:
	for number: int in range(1, 6):
		var paths: Array[SkillPath] = _tree.of_number(number)
		assert_eq(paths.size(), 3)
		for path: SkillPath in paths:
			assert_eq(path.values.size(), 3, path.display_name)
			assert_ne(path.effect, "")


func test_ponto_so_vale_uma_vez_e_tem_nivel_maximo() -> void:
	var learned: SkillSet = SkillSet.new()
	var path: SkillPath = _tree.find(&"mark")
	assert_eq(learned.points, _tree.start_points)
	assert_true(learned.learn(path))
	assert_false(learned.learn(path), "sem pontos")
	learned.points = 9
	learned.learn(path)
	learned.learn(path)
	assert_false(learned.learn(path), "nível máximo")
	assert_eq(learned.points, 7)


func test_salvo_estranho_nao_ensina_o_que_nao_deve() -> void:
	var data: Dictionary = {"points": -4, "levels": {"mark": 99, "heal": 2, "x": 1}}
	var learned: SkillSet = SkillSet.from_data(data, 2)
	assert_eq(learned.points, 0)
	assert_eq(learned.level(&"mark"), 3)
	assert_eq(learned.level(&"heal"), 0, "a cura é do 5")
	assert_eq(SkillSet.from_data(null, 2).points, _tree.start_points, "arquivo antigo")


func test_treino_tem_pontos_proprios_e_muda_o_agente() -> void:
	assert_eq(_tree.basics().size(), 4)
	var learned: SkillSet = SkillSet.new()
	assert_false(learned.can_learn(_tree.find(&"health")), "recruta chega sem treino")
	learned.training = 4
	for path: SkillPath in _tree.basics():
		assert_true(learned.learn(path))
	assert_eq(learned.points, _tree.start_points, "não gasta o ponto do caminho")
	var again: SkillSet = SkillSet.from_data(learned.to_data(), 3)
	assert_eq(again.level(&"speed"), 1)
	var agent: AgentCube = (load("res://agents/agent_cube.tscn") as PackedScene).instantiate()
	add_child_autofree(agent)
	var before: float = agent.damageable.max_health
	agent.skills.learned = learned
	agent.skills.apply_body()
	assert_almost_eq(agent.damageable.max_health, before + 12.0, 0.01)
	assert_almost_eq(agent.skills.power(), 1.08, 0.001)


func test_o_barman_ensina_e_o_vestiario_guarda_por_numero() -> void:
	var lobby: Lobby = LOBBY.instantiate()
	add_child_autofree(lobby)
	var player: AgentCube = lobby.get_node("Player")
	var first: ShopPart = HubScreens.skills(lobby, player)
	assert_true(first.list()[0].can_buy)
	assert_true(first.choose.call(0))
	assert_eq(player.skills.learned.level(&"formation"), 1)
	assert_false(first.list()[1].can_buy, "acabou o ponto")
	assert_true(LockerShelf.become(player, 1))
	var second: ShopPart = HubScreens.skills(lobby, player)
	assert_eq(second.title, "HABILIDADES DO 2")
	assert_true(second.list()[0].can_buy, "o 2 tem o ponto dele")
	assert_true(LockerShelf.become(player, 0))
	assert_eq(player.skills.learned.level(&"formation"), 1, "o 1 não esqueceu")


func test_vitoria_da_um_ponto_e_reconhecimento_mostra_a_onda() -> void:
	var room: Node = ROOM.instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	var squad: Squad = room.get_node("Squad")
	for agent: AgentCube in squad.members:
		if agent.number() == 3:
			agent.skills.learned.learn(_tree.find(&"recon"))
	await wait_until(func() -> bool: return director.alive_count() > 0, 3.0)
	var hit: AttackData = AttackData.new()
	hit.damage = 9999.0
	hit.hitstop_frames = 0
	for node: Node in room.get_children():
		if node is EnemyCube:
			(node.get_node("Damageable") as Damageable).take_hit(hit, Vector3.ZERO, Vector3.ZERO)
			(node as EnemyCube).life.finish()
	assert_eq(director._ghosts.size(), director.data.total_at(2))
	for scene: PackedScene in [
		director.grunt,
		director.charger,
		director.shooter,
		director.binder,
		director.brute,
		director.devourer
	]:
		assert_not_null(director._stats_of(scene))
	director.won = true
	director._leave()
	assert_eq(squad.player.skills.learned.points, _tree.start_points + 1)
