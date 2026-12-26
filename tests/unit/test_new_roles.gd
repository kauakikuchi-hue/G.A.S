extends GutTest
## Suporte protege e refaz; Espreitador some e escolhe quem está sozinho.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const STALKER: PackedScene = preload("res://enemies/enemy_stalker.tscn")
const SUPPORTER: PackedScene = preload("res://enemies/enemy_supporter.tscn")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const HEAVY: AttackData = preload("res://data/attack_heavy.tres")


func before_each() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child_autofree(body)


func _agent(tag: String, at: Vector3) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.tag = tag
	agent.position = at
	add_child_autofree(agent)
	return agent


func _enemy(scene: PackedScene, at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	return enemy


func test_espreitador_escolhe_o_isolado() -> void:
	_agent("1A", Vector3.ZERO)
	_agent("4A", Vector3(1.5, 0, 0))
	var alone: AgentCube = _agent("5A", Vector3(12, 0, 0))
	var lives: Array[Damageable] = []
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		lives.append(node as Damageable)
	var found: Dictionary = EnemyStalker.most_alone(lives)
	assert_eq(found["target"], alone.damageable)
	assert_gt(found["gap"], EnemyStalker.ALONE)


func test_espreitador_some_e_o_dano_o_mostra() -> void:
	var one: AgentCube = _agent("1A", Vector3.ZERO)
	var stalker: EnemyCube = _enemy(STALKER, Vector3(9, 0, 0))
	await wait_physics_frames(60)
	assert_gt(stalker.fade, 0.8)
	assert_null((one.get_node("Aim") as AgentAim).find_target(), "a mira não o acha")
	stalker.life.revive(1000.0)
	stalker.life.take_hit(HEAVY, Vector3.ZERO, stalker.global_position)
	await wait_physics_frames(20)
	assert_lt(stalker.fade, 0.1)
	assert_eq((one.get_node("Aim") as AgentAim).find_target(), stalker)


func test_o_tres_revela_o_espreitador() -> void:
	_agent("3A", Vector3.ZERO)
	var stalker: EnemyCube = _enemy(STALKER, Vector3(5, 0, 0))
	await wait_physics_frames(50)
	assert_false(stalker.life.hidden)


func test_suporte_corta_o_dano_e_solta_ao_cair() -> void:
	_agent("1A", Vector3(0, 0, 14))
	var healer: EnemyCube = _enemy(SUPPORTER, Vector3.ZERO)
	var ward: EnemyCube = _enemy(CHASER, Vector3(2, 0, 0))
	await wait_physics_frames(20)
	assert_eq(ward.life.cover, EnemySupporter.LINK_COVER)
	healer.life.health = 1.0
	healer.life.take_hit(HEAVY, Vector3.ZERO, healer.global_position)
	assert_eq(ward.life.cover, 1.0)


func test_suporte_levanta_o_caido_e_o_pesado_interrompe() -> void:
	_agent("1A", Vector3(0, 0, 30))
	var healer: EnemySupporter = _enemy(SUPPORTER, Vector3.ZERO)
	var ward: EnemyCube = _enemy(CHASER, Vector3(1.5, 0, 0))
	await wait_physics_frames(40)
	ward.stats = ward.stats.duplicate() as EnemyStats
	ward.stats.down_frames = 5000
	ward.life.health = 1.0
	ward.life.take_hit(HEAVY, Vector3.ZERO, ward.global_position)
	await wait_until(func() -> bool: return healer.casting, 5.0)
	assert_true(healer.casting)
	healer.life.take_hit(HEAVY, Vector3.ZERO, healer.global_position)
	assert_false(healer.casting, "o golpe pesado interrompe")
	assert_true(ward.life.is_fallen())
	healer.life.health = healer.life.max_health
	healer._rest = 0
	await wait_until(func() -> bool: return healer.casting, 5.0)
	await wait_physics_frames(EnemySupporter.RITUAL + 5)
	assert_false(ward.life.is_fallen())
	assert_almost_eq(ward.life.health, ward.life.max_health * 0.7, 0.1)


func test_suporte_nao_traz_de_volta_o_finalizado() -> void:
	_agent("1A", Vector3(0, 0, 30))
	var healer: EnemySupporter = _enemy(SUPPORTER, Vector3.ZERO)
	var ward: EnemyCube = _enemy(CHASER, Vector3(1.5, 0, 0))
	await wait_physics_frames(40)
	ward.life.health = 1.0
	ward.life.take_hit(HEAVY, Vector3.ZERO, ward.global_position)
	await wait_until(func() -> bool: return healer.casting, 5.0)
	ward.life.finish()
	await wait_physics_frames(3)
	assert_false(healer.casting)
	await wait_physics_frames(EnemySupporter.RITUAL)
	assert_false(is_instance_valid(ward))
