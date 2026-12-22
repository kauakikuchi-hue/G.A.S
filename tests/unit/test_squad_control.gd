extends GutTest
## Trocar de agente no combate, ordens pela voz do 1 e o que cada número guarda.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")

var _squad: Squad
var _player: AgentCube


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_player = AGENT.instantiate()
	_player.tag = "3F"
	add_child_autofree(_player)
	_squad = Squad.new()
	_squad.data = load("res://data/squad.tres")
	_squad.brain = load("res://data/brain.tres")
	add_child_autofree(_squad)
	_squad.assemble(_player)


func after_each() -> void:
	Session.clear()


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _kill(agent: AgentCube) -> void:
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	hit.hitstop_frames = 0
	agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)


func _dummy(pos: Vector3) -> Damageable:
	var enemy: EnemyCube = GRUNT.instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	enemy.set_physics_process(false)
	return enemy.get_node("Damageable") as Damageable


func test_trocar_passa_o_comando_e_o_antigo_vira_ia() -> void:
	watch_signals(_squad)
	assert_true(_squad.control.take_number(4))
	assert_eq(_squad.player, _member(4))
	assert_true(_member(4).is_player)
	assert_false(_player.is_player)
	assert_signal_emitted(_squad, "control_changed")
	assert_eq(_member(4).damageable.aggro, 1.0)
	assert_lt(_player.damageable.aggro, 1.0)
	_member(4).global_position = Vector3(14, 0, 0)
	await wait_physics_frames(200)
	assert_lt(_player.global_position.distance_to(_member(4).global_position), 7.0, "acompanha")


func test_nao_assume_quem_esta_no_chao() -> void:
	_kill(_member(4))
	assert_false(_squad.control.take_number(4))
	assert_true(_squad.control.take_next())
	assert_eq(_squad.player.number(), 5, "o próximo de pé depois do 3")


func test_quem_cai_passa_o_controle_e_o_cinco_fica_por_ultimo() -> void:
	_member(5).global_position = _player.global_position + Vector3(0.9, 0, 0)
	_kill(_player)
	await wait_physics_frames(SquadControl.FALL_FRAMES + 3)
	assert_ne(_squad.player, _player)
	assert_ne(_squad.player.number(), Squad.MEDIC)
	assert_true(_squad.player.is_player)


func test_ordem_precisa_do_um_de_pe() -> void:
	assert_true(_squad.orders.give(SquadOrders.Kind.DEFEND))
	_kill(_member(1))
	await wait_physics_frames(2)
	assert_eq(_squad.orders.kind, SquadOrders.Kind.FOLLOW)
	assert_false(_squad.orders.give(SquadOrders.Kind.ADVANCE))


func test_repetir_a_ordem_desfaz() -> void:
	_squad.orders.give(SquadOrders.Kind.RETREAT)
	_squad.orders.give(SquadOrders.Kind.RETREAT)
	assert_eq(_squad.orders.kind, SquadOrders.Kind.FOLLOW)


func test_defender_segura_o_lugar_sem_o_jogador() -> void:
	_squad.orders.give(SquadOrders.Kind.DEFEND)
	var post: Vector3 = _squad.orders.point
	_player.global_position = Vector3(20, 0, 0)
	await wait_physics_frames(150)
	for agent: AgentCube in _squad.members:
		if agent != _player:
			assert_lt(agent.global_position.distance_to(post), 7.0, agent.tag)


func test_focar_poe_todos_no_mesmo_alvo() -> void:
	(_player.get_node("Aim") as AgentAim).forced_direction = Vector3.RIGHT
	var near: Damageable = _dummy(Vector3(0, 0, -5))
	var wanted: Damageable = _dummy(Vector3(9, 0, 0))
	near.max_health = 5000.0
	near.health = 5000.0
	assert_true(_squad.orders.give(SquadOrders.Kind.FOCUS))
	assert_eq(_squad.orders.target, wanted)
	await wait_until(func() -> bool: return not wanted.is_alive(), 10.0)
	assert_false(wanted.is_alive())
	assert_eq(near.health, 5000.0, "ninguém atirou no outro")
	await wait_physics_frames(2)
	assert_eq(_squad.orders.kind, SquadOrders.Kind.FOLLOW, "alvo morto encerra a ordem")


func test_focar_sem_inimigo_nao_vale() -> void:
	assert_false(_squad.orders.give(SquadOrders.Kind.FOCUS))


func test_sem_ordem_o_aliado_nao_sai_atras_do_inimigo() -> void:
	var far: Damageable = _dummy(Vector3(0, 0, -9))
	far.max_health = 9000.0
	far.health = 9000.0
	# Conta tiros, não acertos: a mira do aliado erra de propósito.
	var shots: Array[int] = [0]
	for agent: AgentCube in _squad.members:
		agent.shot.fired.connect(func(_hit: Damageable) -> void: shots[0] += 1)
	await wait_physics_frames(240)
	for agent: AgentCube in _squad.members:
		assert_lt(agent.global_position.distance_to(_player.global_position), 6.5, agent.tag)
	assert_gt(shots[0], 0, "mas atira do lugar")


func test_dinheiro_e_da_equipe() -> void:
	_member(2).collect(30)
	assert_eq(_player.wallet.money, 30)


func test_cada_numero_guarda_as_proprias_melhorias() -> void:
	_member(2).shot.set_reload_time(0.75)
	_member(2).gas.state.use()
	var power: GasPower = _member(2).gas.state.power
	Session.store_squad(_squad)
	Session.store(_player)
	Session.swap_number(_player, 2)
	assert_eq(_player.tag, "2F")
	assert_eq(_player.shot.reload_time, 0.75)
	assert_eq(_player.gas.state.power, power)
	assert_lt(_player.damageable.max_health, 100.0)
	Session.swap_number(_player, 3)
	assert_eq(_player.shot.reload_time, 1.0, "o 3 não ganhou a melhoria do 2")


func test_quem_se_perdeu_volta_recruta() -> void:
	_member(4).shot.set_reload_time(0.75)
	_member(5).global_position = Vector3(30, 0, 0)
	_kill(_member(4))
	_squad.clock_of(_member(4)).give_up()
	Session.store_squad(_squad)
	Session.store(_player)
	Session.swap_number(_player, 4)
	assert_eq(_player.shot.reload_time, 1.0)
