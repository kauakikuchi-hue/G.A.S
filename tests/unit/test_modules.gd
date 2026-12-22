extends GutTest
## Módulos de equipe na cena do bunker: cada um precisa dos números certos. E a sala lacrada.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _room: Node
var _director: BunkerDirector
var _at: Vector3


func before_each() -> void:
	Session.clear()
	_room = BUNKER.instantiate()
	(_room.get_node("Player") as AgentCube).is_player = false
	_director = _room.get_node("Director")
	_director.rng.seed = 5
	add_child_autofree(_room)
	await wait_physics_frames(2)
	# A sala do elevador é aberta e não tem inimigo: os módulos são postos nela.
	_at = FloorMap.center_of(_director.plan.start)
	for agent: AgentCube in _director.squad.members:
		agent.set_physics_process(false)
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
		agent.global_position = _at + Vector3(-6.0, 0.0, -6.0 + agent.number())


func after_each() -> void:
	Session.clear()


func _agent(number: int) -> AgentCube:
	for agent: AgentCube in _director.squad.members:
		if agent.number() == number:
			return agent
	return null


func _add(module: Node3D) -> void:
	# Como no jogo: a posição vem antes, porque o módulo monta as bases em volta dela.
	module.position = _at
	_director.add_child(module)


func _stations(module: Node3D) -> Array[Station]:
	var found: Array[Station] = []
	for child: Node in module.get_children():
		if child is Station:
			found.append(child as Station)
	return found


func test_laser_aceso_dispara_o_alarme_uma_vez() -> void:
	var lasers: ModuleLasers = ModuleLasers.new()
	lasers.setup(_director, _director.plan.start)
	_add(lasers)
	var before: int = _director.alive_count()
	_director.squad.player.global_position = _at + Vector3.BACK * ModuleLasers.HALF
	await wait_physics_frames(ModuleLasers.PERIOD + 5)
	assert_eq(_director.alive_count(), before + ModuleLasers.VISITORS)
	assert_false(lasers.is_lit(0), "depois do alarme os feixes descansam")


func test_o_dois_desliga_os_lasers() -> void:
	var lasers: ModuleLasers = ModuleLasers.new()
	lasers.setup(_director, _director.plan.start)
	_add(lasers)
	var station: Station = _stations(lasers)[0]
	assert_eq(station.number, 2)
	station.hold_frames = 10.0
	_agent(2).global_position = station.global_position
	await wait_physics_frames(15)
	assert_false(is_instance_valid(lasers))


func test_cofre_so_anda_com_o_tres_no_diagrama() -> void:
	var vault: ModuleVault = ModuleVault.new()
	vault.setup(_director)
	_add(vault)
	var hands: Station = _stations(vault)[0]
	var diagram: Station = _stations(vault)[1]
	assert_gt(hands.global_position.distance_to(diagram.global_position), 2.5, "dois lugares")
	hands.hold_frames = 40.0
	_agent(4).global_position = hands.global_position
	await wait_physics_frames(20)
	assert_eq(hands.progress(), 0.0, "sem o 3, nada")
	assert_eq(vault.fuse_left(), 1.0, "e o pavio não começou")
	_agent(3).global_position = diagram.global_position
	await wait_physics_frames(20)
	assert_gt(hands.progress(), 0.0)
	assert_lt(vault.fuse_left(), 1.0)
	await wait_physics_frames(40)
	assert_false(is_instance_valid(vault), "aberto")


func test_cofre_explode_no_fim_do_pavio() -> void:
	var vault: ModuleVault = ModuleVault.new()
	vault.setup(_director)
	_add(vault)
	var hands: Station = _stations(vault)[0]
	_agent(4).global_position = hands.global_position
	_agent(3).global_position = _stations(vault)[1].global_position
	await wait_physics_frames(5)
	vault._fuse = 3.0
	var health: float = _agent(4).damageable.health
	await wait_physics_frames(10)
	assert_false(is_instance_valid(vault))
	assert_lt(_agent(4).damageable.health, health)


func test_atmosfera_fecha_na_ordem_cinco_tres_dois() -> void:
	var toxic: ModuleToxic = ModuleToxic.new()
	toxic.setup(_director, _director.plan.start)
	_add(toxic)
	var steps: Array[Station] = _stations(toxic)
	for station: Station in steps:
		assert_gt(station.global_position.distance_to(_at), ModuleToxic.RADIUS, "fora da nuvem")
	for station: Station in steps:
		station.hold_frames = 8.0
	_agent(2).global_position = steps[2].global_position
	await wait_physics_frames(12)
	assert_eq(toxic.step(), 0, "o 2 não adianta o passo dele")
	_agent(Squad.MEDIC).global_position = steps[0].global_position
	_agent(3).global_position = steps[1].global_position
	await wait_physics_frames(40)
	assert_eq(toxic.step(), 3)
	await wait_physics_frames(140)
	assert_false(is_instance_valid(toxic))
	assert_eq(_director.squad.hazard_radius, 0.0)


func test_nuvem_fere_quem_entra() -> void:
	var toxic: ModuleToxic = ModuleToxic.new()
	toxic.setup(_director, _director.plan.start)
	_add(toxic)
	_agent(4).global_position = _at + Vector3(1.0, 0.0, 0.0)
	await wait_physics_frames(MishapGasLeak.BITE_EVERY + 5)
	assert_lt(_agent(4).damageable.health, _agent(4).damageable.max_health)
	assert_eq(_agent(1).damageable.health, _agent(1).damageable.max_health)
	assert_eq(_director.squad.hazard_radius, toxic.radius())


func _wake_team() -> void:
	for agent: AgentCube in _director.squad.members:
		agent.set_physics_process(true)
		(agent.get_node("Brain") as AgentBrain).set_physics_process(true)
	_director.squad.player.global_position = _at + Vector3(-3.0, 0.0, 3.0)


func test_a_equipe_resolve_a_atmosfera_sozinha() -> void:
	var toxic: ModuleToxic = ModuleToxic.new()
	toxic.setup(_director, _director.plan.start)
	_add(toxic)
	_wake_team()
	_agent(Squad.MEDIC).global_position = _at + Vector3(-3.0, 0.0, 2.6)
	await wait_for_signal(toxic.tree_exited, 30.0)
	assert_false(is_instance_valid(toxic), "cada um contorna a nuvem até a base dele")


func test_a_equipe_abre_o_cofre_sozinha() -> void:
	var vault: ModuleVault = ModuleVault.new()
	vault.setup(_director)
	_add(vault)
	_wake_team()
	_agent(4).global_position = _at + Vector3(0.0, 0.0, -1.4)
	var health: float = _agent(4).damageable.health
	await wait_for_signal(vault.tree_exited, 30.0)
	assert_false(is_instance_valid(vault), "o 4 dá a volta no cofre")
	assert_eq(_agent(4).damageable.health, health, "e abre antes de explodir")


## Lacra uma sala vizinha da entrada, com um inimigo dela que está em `enemy_at`.
func _seal_with_enemy_at(enemy_at: Vector3) -> Vector2i:
	var start: Vector2i = _director.plan.start
	var cell: Vector2i = _director.plan.neighbors(start)[0]
	_director.map.open_room(cell)
	_director.plan.rooms[cell].feature = &"sealed"
	for enemy: EnemyCube in _director._home.keys():
		enemy.global_position = enemy_at
		enemy.set_physics_process(false)
	for agent: AgentCube in _director.squad.members:
		agent.global_position = FloorMap.center_of(cell)
	return cell


func test_sala_lacrada_traz_de_volta_quem_saiu() -> void:
	var cell: Vector2i = _seal_with_enemy_at(_at)
	var count: int = _director.alive_count()
	assert_gt(count, 0)
	await wait_physics_frames(20)
	assert_true(_director.map.door_between(_director.plan.start, cell).sealed)
	for enemy: EnemyCube in _director._home:
		assert_eq(FloorMap.cell_of(enemy.global_position), cell, "luta dentro da sala")


func test_sala_lacrada_vazia_abre_sozinha() -> void:
	var cell: Vector2i = _seal_with_enemy_at(_at)
	await wait_physics_frames(20)
	for enemy: EnemyCube in _director._home:
		enemy.global_position = _at
	await wait_physics_frames(20)
	assert_false(_director.map.door_between(_director.plan.start, cell).sealed)


func test_porta_lacrada_nao_empurra_quem_esta_no_vao() -> void:
	var start: Vector2i = _director.plan.start
	var door: FloorDoor = _director.map.door_between(start, _director.plan.neighbors(start)[0])
	door.open()
	await wait_physics_frames(5)
	var cell: Vector2i = _seal_with_enemy_at(_at)
	var inward: Vector3 = (FloorMap.center_of(cell) - door.global_position).normalized()
	var player: AgentCube = _director.squad.player
	player.global_position = door.global_position + inward * 0.2
	player.set_physics_process(true)
	await wait_physics_frames(30)
	assert_true(door.sealed)
	assert_eq(FloorMap.cell_of(player.global_position), cell)
	assert_gt(player.global_position.distance_to(door.global_position), 0.9)


func test_lacrar_nao_revela_portas_nunca_abertas() -> void:
	var cell: Vector2i = _director.plan.neighbors(_director.plan.start)[0]
	var entry: FloorDoor = _director.map.door_between(_director.plan.start, cell)
	entry.open()
	_director.map.seal_room(cell, true)
	assert_false(entry.is_open())
	_director.map.seal_room(cell, false)
	assert_true(entry.is_open(), "a que estava aberta reabre")
	for door: FloorDoor in _director.map.doors:
		if door != entry and door.link.joins(cell):
			assert_false(door.is_open(), "a sala de trás continua por descobrir")


func test_painel_de_senha_so_obedece_a_pessoas() -> void:
	var panel: CodePanel = CodePanel.new()
	panel.setup(_director.squad, [3, 3, 3])
	_add(panel)
	var dials: Array[Station] = _stations(panel)
	var player: AgentCube = _director.squad.player
	var ally: AgentCube = _agent(2) if player.number() != 2 else _agent(1)
	ally.global_position = dials[0].global_position
	player.global_position = dials[2].global_position
	await wait_physics_frames(int(CodePanel.STEP_FRAMES) + 6)
	assert_eq(panel.shown[0], 1, "aliado parado em cima não troca o número")
	assert_eq(panel.shown[2], 2, "o jogador troca")
