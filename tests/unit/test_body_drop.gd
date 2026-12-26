extends GutTest
## Quem cai tomba para longe do golpe, e o ponto do mutante termina no meio do corpo deitado.

# O agente vem primeiro: mutante e agente se citam, e a ordem de carga importa.
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const LIGHT: AttackData = preload("res://data/attack_light.tres")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const SETTLED: int = 50


func before_each() -> void:
	_box(Vector3(200, 1, 200), Vector3(0, -0.5, 0))


func _box(size: Vector3, at: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child_autofree(body)


func _knock(scene: PackedScene, at: Vector3, way: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	enemy.place_asleep(0.0)
	enemy.life.health = 1.0
	enemy.life.take_hit(LIGHT, way, enemy.global_position)
	return enemy


func _flat(from: Vector3, to: Vector3) -> float:
	return Vector2(to.x - from.x, to.z - from.z).length()


func test_a_marca_fica_no_meio_do_corpo_de_todos() -> void:
	var all: Array[EnemyCube] = []
	for file: String in DirAccess.get_files_at("res://enemies"):
		if file.begins_with("enemy_") and file.ends_with(".tscn"):
			var scene: PackedScene = load("res://enemies/" + file)
			all.append(_knock(scene, Vector3(all.size() * 9.0 - 60.0, 0, 0), Vector3.FORWARD))
	assert_gt(all.size(), 10)
	await wait_physics_frames(SETTLED)
	for enemy: EnemyCube in all:
		var who: String = enemy.scene_file_path.get_file()
		assert_lt(_flat(enemy.middle(), enemy.global_position), 0.35, who)
		assert_almost_eq(-enemy.global_position.z, enemy.stats.lie_back, 0.02, who)


func test_o_corpo_nao_pula_enquanto_tomba() -> void:
	var enemy: EnemyCube = _knock(CHASER, Vector3.ZERO, Vector3.RIGHT)
	var last: Vector3 = enemy.global_position
	for i: int in SETTLED:
		await wait_physics_frames(1)
		assert_lt(last.distance_to(enemy.global_position), 0.15)
		last = enemy.global_position
	assert_almost_eq(last.x, enemy.stats.lie_back, 0.02)
	assert_almost_eq(last.y, 0.0, 0.02)


func test_parede_atras_segura_o_corpo() -> void:
	_box(Vector3(6, 3, 0.4), Vector3(0, 1.5, -1.6))
	var enemy: EnemyCube = _knock(CHASER, Vector3.ZERO, Vector3.FORWARD)
	await wait_physics_frames(SETTLED)
	var free: float = 1.4 - enemy.stats.body_size.x * 0.4
	assert_lt(-enemy.global_position.z, free, "não entra na parede")
	assert_lt(_flat(enemy.middle(), enemy.global_position), 0.35, "o corpo fica com a marca")


func test_levanta_onde_o_corpo_estava() -> void:
	var enemy: EnemyCube = _knock(CHASER, Vector3.ZERO, Vector3.FORWARD)
	await wait_physics_frames(SETTLED)
	var lay: Vector3 = enemy.global_position
	enemy.fall.call_up(1.0)
	await wait_physics_frames(FallClock.RISE_FRAMES + 2)
	assert_lt(_flat(lay, enemy.global_position), 0.2)
	assert_lt(_flat(enemy.middle(), enemy.global_position), 0.5)


func test_sem_direcao_cai_de_costas() -> void:
	var enemy: EnemyCube = _knock(CHASER, Vector3.ZERO, Vector3.ZERO)
	await wait_physics_frames(SETTLED)
	assert_almost_eq(_flat(Vector3.ZERO, enemy.global_position), enemy.stats.lie_back, 0.02)
	assert_lt(_flat(enemy.middle(), enemy.global_position), 0.35)
