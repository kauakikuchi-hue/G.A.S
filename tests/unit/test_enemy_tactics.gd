extends GutTest
## Cada ameaça age do seu jeito: antes de ver alguém, ao perceber, chegando e esperando a vez.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const CHARGER: PackedScene = preload("res://enemies/enemy_charger.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const STALKER: PackedScene = preload("res://enemies/enemy_stalker.tscn")
const HENCHMAN: PackedScene = preload("res://enemies/enemy_henchman_small.tscn")
const DATA: TacticsData = EnemyTactics.DATA


func before_each() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60, 1, 60)
	shape.shape = box
	body.position.y = -0.5
	body.add_child(shape)
	add_child_autofree(body)


func _agent_at(at: Vector3) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.position = at
	add_child_autofree(agent)
	agent.damageable.revive(100000.0)
	return agent


## Sem vaga nenhuma: todos têm de esperar.
func _full(agent: AgentCube) -> void:
	agent.damageable.slots = StrikeSlots.new()
	agent.damageable.slots.limit = 0


func _enemy(scene: PackedScene, at: Vector3, serial: int = 0) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	enemy.start_with_attack(serial)
	enemy.place_asleep(0.0)
	enemy.life.revive(100000.0)
	return enemy


func _flat(one: Node3D, other: Node3D) -> float:
	var to: Vector3 = one.global_position - other.global_position
	return Vector2(to.x, to.z).length()


func test_antes_de_ver_alguem_passeia_sem_ir_longe() -> void:
	var walked: int = 0
	var far: float = 0.0
	var homes: Array[Vector3] = []
	var pack: Array[EnemyCube] = []
	for i: int in 6:
		homes.append(Vector3(i * 5.0 - 12.0, 0.0, 0.0))
		pack.append(_enemy(CHASER, homes[i], i))
	var moved: Array[bool] = [false, false, false, false, false, false]
	for k: int in 60:
		await wait_physics_frames(10)
		for i: int in 6:
			var gone: float = pack[i].global_position.distance_to(homes[i])
			far = maxf(far, gone)
			moved[i] = moved[i] or gone > 0.3
	walked = moved.count(true)
	assert_between(walked, 2, 5, "uns passeiam e outros dormem")
	assert_lt(far, DATA.wander_radius + 0.15)
	assert_true(pack[0].asleep)


func test_no_susto_cada_um_leva_o_seu_tempo() -> void:
	_agent_at(Vector3(0, 0, 8))
	var pack: Array[EnemyCube] = []
	for i: int in 4:
		pack.append(_enemy(CHASER, Vector3(i * 2.0 - 3.0, 0, 0), i))
		pack[i].tactics.settle(pack[i].global_position)
		pack[i].wake()
	var left: Dictionary[int, int] = {}
	for frame: int in 40:
		await wait_physics_frames(1)
		for i: int in 4:
			if not left.has(i) and not pack[i].tactics.is_startled():
				left[i] = frame
	assert_eq(left.size(), 4)
	var times: Array[int] = left.values()
	assert_gt(times.max() - times.min(), 3, "não saem todos juntos")
	assert_between(times.max(), DATA.react_min, DATA.react_max + 3)


func test_o_bando_nao_corre_todo_na_mesma_velocidade() -> void:
	var paces: Array[float] = []
	for i: int in 5:
		paces.append(_enemy(CHASER, Vector3(i * 3.0, 0, 0), i).tactics.pace())
	assert_almost_eq(paces.max() as float, 1.0 + DATA.pace_spread, 0.001)
	assert_almost_eq(paces.min() as float, 1.0 - DATA.pace_spread, 0.001)
	assert_eq(paces[0], 1.0)


func test_perseguidores_sem_vaga_cercam_o_alvo() -> void:
	var agent: AgentCube = _agent_at(Vector3.ZERO)
	_full(agent)
	var pack: Array[EnemyCube] = []
	for i: int in 3:
		pack.append(_enemy(CHASER, Vector3(i * 1.3 - 1.3, 0, -5), i))
		pack[i].wake()
	await wait_physics_frames(360)
	var angles: Array[float] = []
	for one: EnemyCube in pack:
		angles.append(atan2(one.global_position.x, one.global_position.z))
		assert_false(one.is_attacking())
	for i: int in 3:
		var gap: float = absf(angle_difference(angles[i], angles[(i + 1) % 3]))
		assert_gt(rad_to_deg(gap), DATA.gap_deg * 0.6, "dois do mesmo lado")


func test_investida_sem_vaga_toma_distancia() -> void:
	var agent: AgentCube = _agent_at(Vector3.ZERO)
	_full(agent)
	var charger: EnemyCube = _enemy(CHARGER, Vector3(0, 0, -2.5))
	charger.wake()
	await wait_physics_frames(150)
	assert_gt(_flat(charger, agent), 4.5)


func test_brutamontes_fica_entre_o_alvo_e_o_fragil() -> void:
	var agent: AgentCube = _agent_at(Vector3.ZERO)
	_full(agent)
	var weak: EnemyCube = _enemy(SHOOTER, Vector3(6, 0, 0))
	weak.wake()
	weak.set_physics_process(false)
	var brute: EnemyCube = _enemy(BRUTE, Vector3(0, 0, -2.4))
	brute.wake()
	await wait_physics_frames(300)
	var to: Vector3 = brute.global_position
	assert_gt(to.normalized().dot(Vector3.RIGHT), 0.85, "na frente do atirador")
	assert_lt(_flat(brute, agent), 5.0)


func test_capanga_pequeno_chega_pelas_costas() -> void:
	var agent: AgentCube = _agent_at(Vector3.ZERO)
	agent.set_physics_process(false)
	var henchman: EnemyCube = _enemy(HENCHMAN, agent.facing() * 7.0)
	henchman.wake()
	await wait_until(henchman.is_attacking, 6.0)
	var from: Vector3 = henchman.global_position.normalized()
	assert_lt(from.dot(agent.facing()), 0.35, "deu a volta")


func test_espreitador_foge_depois_do_bote() -> void:
	var agent: AgentCube = _agent_at(Vector3.ZERO)
	var stalker: EnemyCube = _enemy(STALKER, Vector3(0, 0, -5))
	stalker.wake()
	await wait_until(stalker.is_attacking, 14.0)
	await wait_until(func() -> bool: return not stalker.is_attacking(), 4.0)
	await wait_physics_frames(70)
	assert_gt(_flat(stalker, agent), 4.5)


func test_quem_espera_volta_quando_abre_vaga() -> void:
	var agent: AgentCube = _agent_at(Vector3.ZERO)
	_full(agent)
	var chaser: EnemyCube = _enemy(CHASER, Vector3(0, 0, -1.8))
	chaser.wake()
	await wait_physics_frames(120)
	assert_false(chaser.is_attacking())
	agent.damageable.slots.limit = 1
	await wait_until(chaser.is_attacking, 3.0)
	assert_true(chaser.is_attacking())


## O jogo desliga as salas longe de quem joga: um golpe parado lá não pode segurar um aliado.
func test_golpe_de_sala_desligada_nao_ameaca() -> void:
	var agent: AgentCube = _agent_at(Vector3.ZERO)
	var chaser: EnemyCube = _enemy(CHASER, Vector3(0, 0, -1.6))
	chaser.wake()
	await wait_until(chaser.is_attacking, 3.0)
	assert_gt(chaser.frames_to_hit(agent.damageable), -1)
	chaser.process_mode = Node.PROCESS_MODE_DISABLED
	assert_eq(chaser.frames_to_hit(agent.damageable), -1)
