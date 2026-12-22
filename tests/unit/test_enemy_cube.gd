extends GutTest
## Inimigo de verdade numa cena: aviso, dano na hora certa e área fixa.

const LIGHT: AttackData = preload("res://data/attack_light.tres")
const HEAVY: AttackData = preload("res://data/attack_heavy.tres")

var _agent: AgentCube
var _enemy: EnemyCube


func before_each() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(40, 0.2, 40)
	shape.shape = box
	shape.position.y = -0.1
	ground.add_child(shape)
	add_child_autofree(ground)
	_agent = (load("res://agents/agent_cube.tscn") as PackedScene).instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)
	_enemy = (load("res://enemies/enemy_cube.tscn") as PackedScene).instantiate()
	_enemy.position = Vector3(0, 0, -1.7)
	add_child_autofree(_enemy)


func _health(who: Node) -> float:
	return (who.get_node("Damageable") as Damageable).health


func _warning() -> GroundWarning:
	return _enemy.get_node("Warning") as GroundWarning


func test_dano_so_quando_o_aviso_termina() -> void:
	await wait_until(_enemy.is_attacking, 2.0)
	assert_true(_warning().visible, "aviso aparece junto com o golpe")
	await wait_physics_frames(_enemy.attack.startup_frames - 5)
	assert_eq(_health(_agent), 100.0, "nada antes do fim do aviso")
	await wait_physics_frames(10)
	assert_eq(_health(_agent), 80.0, "um golpe só")


func test_sair_da_area_evita_o_dano() -> void:
	await wait_until(_enemy.is_attacking, 2.0)
	_agent.global_position = Vector3(0, 0, 4)
	await wait_physics_frames(_enemy.attack.startup_frames + 8)
	assert_eq(_health(_agent), 100.0)


func test_apanhar_nao_atrasa_o_aviso_nem_move_a_area() -> void:
	await wait_until(_enemy.is_attacking, 2.0)
	var center: Vector3 = _warning().global_position
	var hit: AttackData = LIGHT
	(_enemy.get_node("Damageable") as Damageable).take_hit(hit, Vector3.FORWARD, Vector3.ZERO)
	await wait_physics_frames(20)
	assert_eq(_warning().global_position, center)
	await wait_physics_frames(_enemy.attack.startup_frames - 15)
	assert_eq(_health(_agent), 80.0)


func test_inimigo_cai_e_some_com_o_aviso() -> void:
	await wait_until(_enemy.is_attacking, 2.0)
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	(_enemy.get_node("Damageable") as Damageable).take_hit(hit, Vector3.FORWARD, Vector3.ZERO)
	assert_false(_warning().visible)
	await wait_physics_frames(EnemyCube.DEATH_FRAMES + 3)
	assert_false(is_instance_valid(_enemy))


func test_golpe_pesado_interrompe_o_inimigo_comum() -> void:
	await wait_until(_enemy.is_attacking, 2.0)
	(_enemy.get_node("Damageable") as Damageable).take_hit(HEAVY, Vector3.FORWARD, Vector3.ZERO)
	assert_false(_enemy.is_attacking())
	assert_true(_enemy.is_staggered())
	assert_false(_warning().visible)


func test_agente_cai_e_volta_com_vida_cheia() -> void:
	_enemy.global_position = Vector3(0, 0, -15)
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	(_agent.get_node("Damageable") as Damageable).take_hit(hit, Vector3.FORWARD, Vector3.ZERO)
	assert_true(_agent.is_down())
	await wait_physics_frames(_agent.stats.respawn_frames + 5)
	assert_false(_agent.is_down())
	assert_eq(_health(_agent), _agent.stats.max_health)


func test_inimigo_nao_mira_em_inimigo() -> void:
	var nodes: Array[Node] = [_enemy.get_node("Damageable")]
	assert_null(EnemyCube.nearest_agent(Vector3.ZERO, nodes, 50.0))


func test_aviso_inimigo_e_longo_e_da_para_sair_andando() -> void:
	var slam: AttackData = _enemy.attack
	var light: AttackData = LIGHT
	assert_gt(slam.startup_frames, light.startup_frames * 5)
	var walked: float = _agent.stats.move_speed * slam.startup_frames / 60.0
	assert_gt(walked, slam.reach * 2.0, "atravessa a área inteira antes do golpe")
