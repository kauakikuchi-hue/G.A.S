extends GutTest
## Golpe de alvo único: a marca segue, trava no fim e só fere o alvo.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const ENEMY: PackedScene = preload("res://enemies/enemy_cube.tscn")

var _agent: AgentCube
var _enemy: EnemyCube


func before_each() -> void:
	_box(Vector3(0, -0.1, 0), Vector3(60, 0.2, 60))
	_agent = _spawn_agent(Vector3.ZERO)
	_enemy = ENEMY.instantiate()
	_enemy.position = Vector3(0, 0, -3.5)
	add_child_autofree(_enemy)
	_enemy.start_with_attack(1)
	await wait_until(_enemy.is_attacking, 2.0)


func _spawn_agent(pos: Vector3) -> AgentCube:
	var a: AgentCube = AGENT.instantiate()
	a.is_player = false
	a.position = pos
	add_child_autofree(a)
	return a


func _box(pos: Vector3, box_size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	add_child_autofree(body)


func _health(who: Node) -> float:
	return (who.get_node("Damageable") as Damageable).health


func _mark() -> Vector3:
	return _enemy.strike_center()


func _until_hit() -> int:
	return _enemy.attack.startup_frames + 4


func test_marca_segue_o_alvo_e_acerta() -> void:
	var damage: float = _enemy.attack.damage
	var frames: int = _until_hit()
	await wait_physics_frames(15)
	_agent.global_position = Vector3(3, 0, 0)
	await wait_physics_frames(3)
	assert_almost_eq(_mark().x, 3.0, 0.1)
	await wait_physics_frames(frames - 18)
	assert_eq(_health(_agent), 100.0 - damage)


func test_so_o_alvo_leva_dano() -> void:
	var other: AgentCube = _spawn_agent(Vector3(0.85, 0, 0.2))
	await wait_physics_frames(_until_hit())
	assert_lt(_health(_agent), 100.0)
	assert_eq(_health(other), 100.0, "quem está do lado não apanha")


func test_esquiva_na_hora_evita() -> void:
	await wait_physics_frames(_enemy.attack.startup_frames - 6)
	(_agent.get_node("Dodge") as AgentDodge).request()
	await wait_physics_frames(14)
	assert_eq(_health(_agent), 100.0)


func test_parede_no_meio_solta_a_mira() -> void:
	_box(Vector3(0, 0.75, -1.7), Vector3(6, 1.5, 0.4))
	await wait_physics_frames(6)
	assert_false(_enemy.is_attacking())
	await wait_physics_frames(20)
	assert_eq(_health(_agent), 100.0)


func test_andar_nao_basta_depois_que_a_marca_trava() -> void:
	for path: String in ["pounce", "crush"]:
		var a: AttackData = load("res://data/attack_enemy_%s.tres" % path)
		assert_lt(_agent.stats.move_speed * a.lock_frames / 60.0, a.reach, path)


func test_golpes_se_alternam() -> void:
	assert_true(_enemy.attack.tracks_target)
	await wait_until(func() -> bool: return not _enemy.attack.tracks_target, 3.0)
	assert_false(_enemy.attack.tracks_target)
