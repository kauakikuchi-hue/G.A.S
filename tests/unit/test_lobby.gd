extends GutTest
## Clube, viagem entre mapas e fim da missão.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")


func after_each() -> void:
	Session.clear()


func _agent() -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	add_child_autofree(agent)
	return agent


func _lobby() -> Lobby:
	var lobby: Lobby = LOBBY.instantiate()
	add_child_autofree(lobby)
	return lobby


func test_sessao_leva_numero_dinheiro_gas_e_melhoria() -> void:
	var before: AgentCube = _agent()
	before.become("4F")
	before.wallet.add(70)
	before.shot.set_reload_time(0.75)
	before.gas.request()
	var power: GasPower = before.gas.state.power
	Session.store(before)
	var after: AgentCube = _agent()
	Session.restore(after)
	assert_eq(after.tag, "4F")
	assert_eq(after.shot.magazine.data.display_name, "Rifle de assalto")
	assert_eq(after.shot.magazine.reload_time, 0.75)
	assert_eq(after.wallet.money, 70)
	assert_eq(after.gas.state.power, power)
	assert_eq(after.gas.state.uses_left, 3, "usos voltam entre missões")
	assert_eq(after.damageable.max_health, 85.0, "vida máxima perdida continua")
	assert_eq(after.damageable.health, 85.0)


func test_sem_sessao_o_agente_fica_como_a_cena() -> void:
	var agent: AgentCube = _agent()
	Session.restore(agent)
	assert_eq(agent.tag, "1A")


func test_clube_comeca_na_equipe_f_e_ninguem_luta() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	assert_eq(player.tag, "1F")
	assert_false(player.gas.can_process())
	assert_false(player.shot.can_process())
	assert_gt(lobby.get_node("Patrons").get_child_count(), 15)


func test_vestiario_passa_pelos_cinco_numeros() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	var stand: ShopStand = lobby.get_node("LockerSpot").get_child(0)
	var seen: Array[String] = []
	for i: int in 5:
		stand.triggered.emit()
		seen.append(player.tag)
	assert_eq(seen, ["2F", "3F", "4F", "5F", "1F"] as Array[String])


func test_da_para_andar_ate_o_quadro_e_o_vestiario() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	await wait_physics_frames(3)
	for spot: String in ["MissionSpot", "LockerSpot", "PathSpot1", "PathSpot2", "PathSpot3"]:
		var pos: Vector3 = (lobby.get_node(spot) as Node3D).global_position
		var ray: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.8, 0.8, 0.8)
		ray.shape = box
		ray.transform.origin = pos + Vector3.UP * 0.6
		ray.collision_mask = 1
		var hits: Array = player.get_world_3d().direct_space_state.intersect_shape(ray)
		assert_eq(hits.size(), 0, "%s livre" % spot)


func test_ultima_onda_e_queda_encerram_a_missao() -> void:
	var room: Node = (load("res://levels/test_room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	var player: AgentCube = room.get_node("Player")
	await wait_until(func() -> bool: return director.alive_count() > 0, 3.0)
	director.wave = director.data.mission_waves
	var hit: AttackData = AttackData.new()
	hit.damage = 9999.0
	hit.hitstop_frames = 0
	for node: Node in room.get_children():
		if node is EnemyCube:
			(node.get_node("Damageable") as Damageable).take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_true(director.leaving)
	director.leaving = false
	player.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_false(director.leaving, "a equipe continua sem o jogador")
	for ally: AgentCube in (room.get_node("Squad") as Squad).members:
		ally.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_true(director.leaving)
	assert_false(director.won)
	assert_eq(director.alive_count(), 0)
