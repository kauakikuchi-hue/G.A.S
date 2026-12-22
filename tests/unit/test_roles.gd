extends GutTest
## Papéis dos inimigos: atirador, bloqueio do tanque e fogo amigo entre mutantes.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")
const PISTOL: AttackData = preload("res://data/attack_pistol.tres")
const HEAVY: AttackData = preload("res://data/attack_heavy.tres")

var _agent: AgentCube


func before_each() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)


func _box(pos: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = pos
	body.add_child(shape)
	add_child_autofree(body)


func _spawn(scene: PackedScene, pos: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	return enemy


func _life(enemy: EnemyCube) -> Damageable:
	return enemy.get_node("Damageable") as Damageable


func test_atirador_acerta_de_longe_quem_fica_parado() -> void:
	var enemy: EnemyCube = _spawn(SHOOTER, Vector3(0, 0, -7))
	await wait_until(enemy.is_attacking, 3.0)
	await wait_physics_frames(enemy.attack.startup_frames - 6)
	assert_eq(_agent.damageable.health, 100.0, "nada antes do fim da mira")
	await wait_physics_frames(12)
	assert_eq(_agent.damageable.health, 100.0 - enemy.attack.damage)


func test_sair_da_linha_travada_evita_o_tiro() -> void:
	var enemy: EnemyShooter = _spawn(SHOOTER, Vector3(0, 0, -7)) as EnemyShooter
	await wait_until(enemy.is_locked, 4.0)
	_agent.global_position.x += 1.5
	await wait_physics_frames(20)
	assert_eq(_agent.damageable.health, 100.0)


func test_cobertura_solta_a_mira() -> void:
	var enemy: EnemyShooter = _spawn(SHOOTER, Vector3(0, 0, -7)) as EnemyShooter
	await wait_until(enemy.is_attacking, 3.0)
	_box(Vector3(0, 0.55, -2), Vector3(4, 1.1, 0.9))
	await wait_physics_frames(3)
	assert_false(enemy.is_attacking())
	assert_eq(_agent.damageable.health, 100.0)


func test_golpe_pesado_interrompe_o_atirador() -> void:
	var enemy: EnemyCube = _spawn(SHOOTER, Vector3(0, 0, -7))
	await wait_until(enemy.is_attacking, 3.0)
	_life(enemy).health = 90.0
	_life(enemy).take_hit(HEAVY, Vector3.BACK, Vector3.ZERO)
	assert_false(enemy.is_attacking())


func test_tanque_bloqueia_tiro_so_pela_frente() -> void:
	var brute: EnemyCube = _spawn(BRUTE, Vector3(0, 0, -12))
	await wait_physics_frames(110)
	var life: Damageable = _life(brute)
	var full: float = life.max_health
	life.take_hit(PISTOL, Vector3.FORWARD, Vector3.ZERO)
	assert_eq(life.health, full, "tiro de frente para na placa")
	life.take_hit(PISTOL, Vector3.RIGHT, Vector3.ZERO)
	assert_eq(life.health, full - PISTOL.damage, "de lado, fere")
	life.take_hit(HEAVY, Vector3.FORWARD, Vector3.ZERO)
	assert_lt(life.health, full - PISTOL.damage, "golpe corpo a corpo passa")


func test_tanque_abre_a_guarda_ao_golpear() -> void:
	var brute: EnemyCube = _spawn(BRUTE, Vector3(0, 0, -2.6))
	await wait_until(brute.is_attacking, 3.0)
	assert_ne(_life(brute).guard, Vector3.ZERO)
	await wait_physics_frames(brute.attack.startup_frames + 6)
	assert_eq(_life(brute).guard, Vector3.ZERO)


func test_investida_fere_outro_mutante() -> void:
	var charger: EnemyCube = _spawn(
		load("res://enemies/enemy_charger.tscn") as PackedScene, Vector3(0, 0, -6)
	)
	await wait_until(charger.is_attacking, 3.0)
	var grunt: EnemyCube = _spawn(GRUNT, Vector3(0, 0, -3))
	await wait_physics_frames(charger.attack.startup_frames + 16)
	assert_lt(_life(grunt).health, _life(grunt).max_health)


func test_grupos_tem_no_maximo_sete_e_misturam_papeis() -> void:
	var data: WaveData = load("res://data/waves.tres")
	for wave: int in range(1, data.grunts.size() + 1):
		assert_between(data.total_at(wave), 4, 7)
	assert_gt(WaveData.count_at(data.shooters, 5), 0)
	assert_gt(WaveData.count_at(data.brutes, 5), 0)
