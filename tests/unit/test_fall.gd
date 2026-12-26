extends GutTest
## Mutante que zera a vida cai, conta e levanta; só morre quando alguém finaliza.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const BINDER: PackedScene = preload("res://enemies/enemy_binder.tscn")
const LIGHT: AttackData = preload("res://data/attack_light.tres")

var _enemy: EnemyCube


func before_each() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child_autofree(body)
	_enemy = _add(CHASER, Vector3.ZERO)


func _add(scene: PackedScene, at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	return enemy


func _agent(at: Vector3) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.position = at
	add_child_autofree(agent)
	return agent


func _drop(enemy: EnemyCube) -> void:
	enemy.life.health = 1.0
	enemy.life.take_hit(LIGHT, Vector3.FORWARD, enemy.global_position)


func test_zerar_a_vida_derruba_e_nao_mata() -> void:
	watch_signals(_enemy.life)
	await wait_physics_frames(EnemyCube.SPAWN_FRAMES + 2)
	_drop(_enemy)
	assert_signal_emit_count(_enemy.life, "downed", 1)
	assert_signal_not_emitted(_enemy.life, "died")
	assert_true(_enemy.life.is_fallen())
	assert_false(_enemy.is_alive(), "ninguém mira em quem está caído")
	assert_false(_enemy.life.can_be_hit())
	await wait_physics_frames(EnemyCube.DEATH_FRAMES + 5)
	assert_true(is_instance_valid(_enemy), "o corpo fica no chão")
	assert_true((_enemy.get_node("CollisionShape3D") as CollisionShape3D).disabled)


func test_morte_certa_nao_olha_protecao_nem_queda() -> void:
	var fallen: EnemyCube = _add(CHASER, Vector3(6, 0, 0))
	await wait_physics_frames(EnemyCube.SPAWN_FRAMES + 2)
	var life: Damageable = _enemy.life
	watch_signals(life)
	life.shielded = true
	life.invulnerable = true
	life.damage_multiplier = 0.0
	life.crush(LIGHT)
	assert_false(life.is_alive())
	assert_signal_not_emitted(life, "downed", "não fica esperando levantar")
	life.crush(LIGHT)
	assert_signal_emit_count(life, "died", 1, "morre uma vez só")
	_drop(fallen)
	assert_true(fallen.life.is_fallen())
	fallen.life.crush(LIGHT)
	assert_false(fallen.life.is_fallen())
	await wait_physics_frames(EnemyCube.DEATH_FRAMES + 5)
	assert_false(is_instance_valid(fallen))


func test_levanta_com_metade_da_vida_e_demora_para_atacar() -> void:
	_agent(Vector3(0, 0, 1.6))
	await wait_physics_frames(EnemyCube.SPAWN_FRAMES + 2)
	assert_eq(_enemy.stats.down_frames, 360)
	_drop(_enemy)
	await wait_physics_frames(355)
	assert_true(_enemy.life.is_fallen())
	await wait_physics_frames(8)
	assert_false(_enemy.life.is_fallen())
	assert_true(_enemy.fall.is_rising())
	assert_almost_eq(_enemy.life.health, _enemy.life.max_health * 0.5, 0.1)
	assert_true(_enemy.life.can_be_hit(), "já apanha enquanto levanta")
	assert_false(_enemy.is_attacking())
	await wait_until(_enemy.is_attacking, 3.0)
	assert_true(_enemy.is_attacking(), "volta a lutar")


func test_finalizado_morre_e_o_corpo_some() -> void:
	watch_signals(_enemy.life)
	_drop(_enemy)
	_enemy.life.finish()
	assert_signal_emit_count(_enemy.life, "died", 1)
	assert_false(_enemy.life.is_fallen())
	await wait_physics_frames(EnemyCube.DEATH_FRAMES + 3)
	assert_false(is_instance_valid(_enemy))


func test_ficha_sem_contagem_morre_direto() -> void:
	var enemy: EnemyCube = CHASER.instantiate()
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.down_frames = 0
	add_child_autofree(enemy)
	watch_signals(enemy.life)
	_drop(enemy)
	assert_signal_emitted(enemy.life, "died")


func test_quem_esta_sendo_finalizado_nao_levanta() -> void:
	_drop(_enemy)
	_enemy.fall.held = true
	var before: int = _enemy.fall.left
	await wait_physics_frames(20)
	assert_eq(_enemy.fall.left, before)


func test_levantar_embaixo_de_alguem_nao_prende() -> void:
	await wait_physics_frames(EnemyCube.SPAWN_FRAMES + 2)
	_drop(_enemy)
	await wait_physics_frames(3)
	var agent: AgentCube = _agent(_enemy.global_position)
	agent.damageable.shielded = true
	_enemy.fall.call_up(0.5)
	agent.move_intent = Vector3.RIGHT
	await wait_physics_frames(60)
	assert_gt(agent.global_position.distance_to(_enemy.global_position), 0.8)


func test_quem_cai_solta_o_que_prendia() -> void:
	var agent: AgentCube = _agent(Vector3(3, 0, 0))
	var binder: EnemyBinder = _add(BINDER, Vector3(6, 0, 0))
	agent.bind.hold(binder, 600)
	binder._prisoners.append(agent)
	_drop(binder)
	await wait_physics_frames(2)
	assert_false(agent.bind.is_held())


func test_chefes_ficam_mais_tempo_no_chao_e_levantam_fracos() -> void:
	for name: String in ["villain", "villain_doctor", "villain_matriarch", "henchman_big"]:
		var sheet: EnemyStats = load("res://data/enemy_%s_stats.tres" % name)
		assert_eq(sheet.down_frames, 480, name)
		assert_eq(sheet.rise_health, 0.15, name)
	for name: String in ["brute", "devourer"]:
		var sheet: EnemyStats = load("res://data/enemy_%s_stats.tres" % name)
		assert_eq(sheet.down_frames, 420, name)
		assert_eq(sheet.rise_health, 0.5, name)


func test_cartao_fica_no_chao_mesmo_se_o_dono_levanta() -> void:
	var player: AgentCube = _agent(Vector3(30.0, 0.0, 0.0))
	player.tag = "1F"
	var squad: Squad = Squad.new()
	squad.data = load("res://data/squad.tres")
	squad.brain = load("res://data/brain.tres")
	add_child_autofree(squad)
	squad.assemble(player)
	# Ninguém da equipe chega perto do cartão.
	for agent: AgentCube in squad.members:
		agent.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	var card: KeyCard = KeyCard.new().setup(squad, _enemy)
	add_child_autofree(card)
	await wait_physics_frames(EnemyCube.SPAWN_FRAMES + 2)
	assert_gt(card.global_position.y, 1.0, "na cabeça de quem carrega")
	_drop(_enemy)
	await wait_physics_frames(3)
	assert_lt(card.global_position.y, 1.0, "no chão")
	_enemy.fall.call_up(0.5)
	await wait_physics_frames(5)
	assert_true(_enemy.is_alive())
	assert_lt(card.global_position.y, 1.0, "continua no chão")
