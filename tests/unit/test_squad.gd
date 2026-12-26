extends GutTest
## Equipe de cinco: janela de levantar, só o 5 levanta, e a IA não fere aliado.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const ROOM: PackedScene = preload("res://levels/test_room.tscn")

var _squad: Squad
var _player: AgentCube


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_make(1)


func _make(number: int) -> void:
	if _player:
		_player.free()
		_squad.free()
	_player = AGENT.instantiate()
	_player.is_player = false
	_player.tag = "%dF" % number
	add_child_autofree(_player)
	_squad = Squad.new()
	_squad.data = load("res://data/squad.tres")
	_squad.brain = load("res://data/brain.tres")
	add_child_autofree(_squad)
	_squad.assemble(_player)


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _kill(agent: AgentCube) -> void:
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	hit.hitstop_frames = 0
	hit.knockback = 0.0
	agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)


func test_janela_cai_pela_metade_ate_tres_segundos() -> void:
	var seconds: Array[int] = []
	for i: int in range(1, 8):
		seconds.append(DownClock.window(_squad.data, i) / 60)
	assert_eq(seconds, [60, 30, 15, 7, 3, 3, 3] as Array[int])


func test_equipe_tem_os_cinco_numeros() -> void:
	_make(3)
	var numbers: Array = _squad.members.map(func(a: AgentCube) -> int: return a.number())
	numbers.sort()
	assert_eq(numbers, [1, 2, 3, 4, 5])


func test_medico_de_ia_vai_ate_o_caido_e_levanta() -> void:
	_player.global_position = Vector3(6, 0, 0)
	_kill(_player)
	assert_true(_player.is_down())
	await wait_until(func() -> bool: return not _player.is_down(), 6.0)
	assert_false(_player.is_down())
	assert_almost_eq(_player.damageable.health, 40.0, 0.01)
	assert_eq(_squad.casualties(), 0, "salvo não conta como baixa")
	assert_eq(_player.collision_layer, AgentCube.BODY_LAYER)


func test_so_o_cinco_levanta() -> void:
	_kill(_member(5))
	assert_true(_squad.is_lost(_member(5)), "ninguém levanta o 5")
	_kill(_member(2))
	assert_true(_squad.is_lost(_member(2)), "sem o 5, a queda é definitiva")
	assert_eq(_squad.casualties(), 2)


func test_tempo_esgotado_vira_baixa() -> void:
	_member(5).process_mode = Node.PROCESS_MODE_DISABLED
	_member(5).global_position = Vector3(20, 0, 0)
	_kill(_member(4))
	_squad.clock_of(_member(4)).left = 5
	await wait_physics_frames(8)
	assert_true(_squad.is_lost(_member(4)))
	assert_eq(_squad.casualties(), 1)


func test_equipe_so_acaba_com_todos_no_chao() -> void:
	watch_signals(_squad)
	for agent: AgentCube in _squad.members.slice(0, 4):
		_kill(agent)
	assert_signal_not_emitted(_squad, "wiped")
	_kill(_squad.members[4])
	assert_signal_emitted(_squad, "wiped")


func test_aliado_acompanha_o_jogador() -> void:
	_player.global_position = Vector3(12, 0, -8)
	await wait_physics_frames(200)
	for agent: AgentCube in _squad.members:
		assert_lt(agent.global_position.distance_to(_player.global_position), 6.5, agent.tag)


func test_aliado_mata_inimigo_sem_ferir_a_equipe() -> void:
	var enemy: EnemyCube = (load("res://enemies/enemy_cube.tscn") as PackedScene).instantiate()
	enemy.position = Vector3(8, 0, 0)
	add_child_autofree(enemy)
	enemy.set_physics_process(false)
	var dmg: Damageable = enemy.get_node("Damageable")
	await wait_until(func() -> bool: return not dmg.is_alive(), 15.0)
	assert_false(dmg.is_alive())
	for agent: AgentCube in _squad.members:
		assert_eq(agent.damageable.health, 100.0, agent.tag)


func test_empurrado_para_dentro_da_parede_volta() -> void:
	var room: Node = ROOM.instantiate()
	add_child_autofree(room)
	var player: AgentCube = room.get_node("Player")
	player.is_player = false
	await wait_physics_frames(3)
	player.global_position = Vector3(0.0, 0.0, 12.6)
	await wait_physics_frames(2)
	assert_lt(player.global_position.z, 11.8)


func _settle() -> void:
	_player.global_position = Vector3(2, 0, 2)
	await wait_physics_frames(150)


func test_formacao_em_linha_acelera_so_na_posicao() -> void:
	_make(2)
	(_member(1).get_node("Brain") as AgentBrain).data = _squad.brain
	await _settle()
	assert_true(_squad.formation_holds())
	assert_gt(_player.squad_speed, 1.0)
	_member(4).global_position = Vector3(20, 0, 20)
	await wait_physics_frames(2)
	assert_eq(_member(4).squad_speed, 1.0, "longe do lugar não ganha")
	_kill(_member(1))
	await wait_physics_frames(2)
	assert_eq(_player.squad_speed, 1.0, "sem o 1 de pé, a formação não vale")


func test_jogador_no_1_troca_a_formacao() -> void:
	var before: FormationData = _squad.formation()
	(_player.get_node("Ability") as AgentAbility).request()
	assert_ne(_squad.formation(), before)
	(_member(3).get_node("Ability") as AgentAbility).request()
	assert_eq(_squad.formation(), _squad.data.formations[1], "só o 1 troca")


func test_so_o_cinco_cura_e_a_retranca_acelera() -> void:
	_make(5)
	var ability: AgentAbility = _player.get_node("Ability")
	_player.damageable.health = 50.0
	(_member(3).get_node("Ability") as AgentAbility).request()
	assert_eq(_player.damageable.health, 50.0)
	ability.request()
	ability.request()
	assert_eq(_player.damageable.health, 80.0, "uma cura por espera")
	assert_almost_eq(ability.readiness(), 0.0, 0.01)
	(_member(1).get_node("Brain") as AgentBrain).process_mode = Node.PROCESS_MODE_DISABLED
	_squad.set_formation(1)
	await _settle()
	assert_gt(_squad.medic_rate(_player), 1.0)


func test_medico_de_ia_cura_ferido() -> void:
	_player.damageable.health = 40.0
	await wait_physics_frames(30)
	assert_eq(_player.damageable.health, 70.0)


func test_bruto_contorna_a_parede_comprida() -> void:
	# A equipe do before_each ocuparia a mesma sala.
	_squad.free()
	_player.free()
	var room: Node = ROOM.instantiate()
	(room.get_node("WaveDirector") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(room.get_node("Squad") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(room)
	var player: AgentCube = room.get_node("Player")
	player.global_position = Vector3(-2.6, 0.0, 6.4)
	player.damageable.invulnerable = true
	var brute: EnemyCube = BRUTE.instantiate()
	brute.position = Vector3(-5.7, 0.0, -4.6)
	room.add_child(brute)
	await wait_until(func() -> bool: return brute.global_position.z > -1.0, 15.0)
	assert_gt(brute.global_position.z, -1.0)


func test_bruto_nao_trava_na_ponta_da_parede_fina() -> void:
	_squad.free()
	_player.free()
	var room: Node = ROOM.instantiate()
	(room.get_node("WaveDirector") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	(room.get_node("Squad") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	add_child_autofree(room)
	for agent: AgentCube in (room.get_node("Squad") as Squad).members:
		agent.global_position = Vector3(-10.2, 0.0, -2.5)
		agent.damageable.invulnerable = true
	var brute: EnemyCube = BRUTE.instantiate()
	brute.position = Vector3(1.4, 0.0, -2.456)
	room.add_child(brute)
	await wait_until(func() -> bool: return brute.global_position.x < -1.0, 8.0)
	assert_lt(brute.global_position.x, -1.0)
