extends GutTest
## Mutação pelo gás: a nuvem, o rugido e o que muda em cada papel.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")
const CHARGER: PackedScene = preload("res://enemies/enemy_charger.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const BINDER: PackedScene = preload("res://enemies/enemy_binder.tscn")
const PISTOL: AttackData = preload("res://data/attack_pistol.tres")
const HEAVY: AttackData = preload("res://data/attack_heavy.tres")
const DATA: MutationData = preload("res://data/mutation.tres")

var _agent: AgentCube


func before_each() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(80, 1, 80))
	_agent = _add_agent(Vector3.ZERO)


func after_each() -> void:
	get_tree().paused = false


func _add_agent(pos: Vector3) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.position = pos
	add_child_autofree(agent)
	return agent


func _box(pos: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = pos
	body.add_child(shape)
	add_child_autofree(body)


## Já nascido; longe do agente, a não ser que o teste diga outra coisa.
func _spawn(scene: PackedScene, pos: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	enemy._spawn_left = 0
	return enemy


func _mutated(scene: PackedScene, pos: Vector3) -> EnemyCube:
	var enemy: EnemyCube = _spawn(scene, pos)
	enemy.mutate()
	await wait_physics_frames(DATA.roar_frames + 2)
	assert_true(enemy.mutation.is_mutated())
	return enemy


func _life(enemy: EnemyCube) -> Damageable:
	return enemy.get_node("Damageable") as Damageable


func _cloud(at: Vector3) -> MutantCloud:
	var cloud: MutantCloud = MutantCloud.leave(self, at)
	autofree(cloud)
	return cloud


## Sorteio que sempre dá certo ou sempre falha: procura uma semente assim.
func _rig(cloud: MutantCloud, works: bool) -> void:
	for value: int in 100:
		cloud.rng.seed = value
		if (cloud.rng.randf() < DATA.chance) == works:
			cloud.rng.seed = value
			return


func test_levantar_quem_usou_gas_deixa_nuvem_e_limpa_a_doenca() -> void:
	var squad: Squad = Squad.new()
	squad.data = load("res://data/squad.tres")
	squad.brain = load("res://data/brain.tres")
	_agent.tag = "5F"
	add_child_autofree(squad)
	squad.assemble(_agent)
	for agent: AgentCube in squad.members:
		agent.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	var clean: AgentCube = squad.members[1]
	var dosed: AgentCube = squad.members[2]
	dosed.gas.state.use()
	dosed.gas.state.disease = load("res://data/disease_thin.tres")
	var spent: float = dosed.gas.state.max_fraction
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	hit.hitstop_frames = 0
	for agent: AgentCube in [clean, dosed]:
		agent.global_position = Vector3(1.0, 0, 0)
		agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	await wait_physics_frames(squad.data.revive_frames + 10)
	assert_false(clean.is_down())
	assert_false(dosed.is_down())
	var clouds: Array[Node] = (get_children() + squad.get_children()).filter(
		func(n: Node) -> bool: return n is MutantCloud
	)
	assert_eq(clouds.size(), 1, "só quem usou gás deixa nuvem")
	assert_null(dosed.gas.state.disease)
	assert_eq(dosed.gas.state.max_fraction, spent, "a vida gasta não volta")
	assert_false(dosed.gas.state.dosed)
	for cloud: Node in clouds:
		cloud.free()


func test_nuvem_sorteia_uma_vez_por_mutante() -> void:
	var cloud: MutantCloud = _cloud(Vector3(20, 0, 0))
	_rig(cloud, false)
	var enemy: EnemyCube = _spawn(GRUNT, Vector3(20, 0, 0))
	enemy.stats = enemy.stats.duplicate()
	enemy.stats.move_speed = 0.0
	await wait_physics_frames(3)
	_rig(cloud, true)
	await wait_physics_frames(10)
	assert_false(enemy.mutation.is_roaring())
	var other: EnemyCube = _spawn(GRUNT, Vector3(21, 0, 0.5))
	await wait_physics_frames(3)
	assert_true(other.mutation.is_roaring())


func test_nuvem_respeita_o_limite_e_acaba() -> void:
	for i: int in DATA.max_alive:
		_spawn(BRUTE, Vector3(-20, 0, i * 4)).mutate()
	var cloud: MutantCloud = _cloud(Vector3(20, 0, 0))
	_rig(cloud, true)
	var enemy: EnemyCube = _spawn(GRUNT, Vector3(20, 0, 0))
	await wait_physics_frames(3)
	assert_false(enemy.mutation.is_roaring())
	cloud._left = 1
	await wait_physics_frames(3)
	assert_false(is_instance_valid(cloud))


func test_rugindo_sofre_mais_e_golpe_pesado_cancela() -> void:
	for scene: PackedScene in [GRUNT, BRUTE]:
		var enemy: EnemyCube = _spawn(scene, Vector3(20, 0, 0))
		enemy.mutate()
		await wait_physics_frames(3)
		var before: float = _life(enemy).health
		_life(enemy).take_hit(PISTOL, Vector3.BACK, Vector3.ZERO)
		assert_almost_eq(before - _life(enemy).health, PISTOL.damage * DATA.roar_weakness, 0.01)
		assert_true(enemy.mutation.is_roaring(), "tiro comum não corta")
		_life(enemy).take_hit(HEAVY, Vector3.BACK, Vector3.ZERO)
		await wait_physics_frames(DATA.roar_frames + 5)
		assert_false(enemy.mutation.is_mutated())
		enemy.free()


func test_frenetico_bate_tres_vezes() -> void:
	var enemy: EnemyCube = await _mutated(GRUNT, Vector3(0, 0, -8))
	assert_gt(enemy.stats.move_speed, 5.2)
	_agent.damageable.revive(1000.0)
	await wait_until(enemy.is_attacking, 4.0)
	var seen: Array[AttackData] = []
	for i: int in 160:
		if not enemy.is_attacking():
			break
		if not seen.has(enemy.attack):
			seen.append(enemy.attack)
		await wait_physics_frames(1)
	assert_eq(seen.size(), 3)
	assert_lt(_agent.damageable.health, 1000.0)


func test_investida_ricocheteia_na_parede() -> void:
	_box(Vector3(0, 1, 1.5), Vector3(12, 2, 1))
	var enemy: EnemyCube = await _mutated(CHARGER, Vector3(0, 0, -9))
	await wait_until(enemy.is_attacking, 4.0)
	_agent.global_position = Vector3(5, 0, -3)
	await wait_until(func() -> bool: return enemy._bounces_left < DATA.ricochets, 3.0)
	assert_true(enemy.is_attacking())
	assert_gt(enemy._dir.dot(_agent.global_position - enemy._center), 0.0)
	assert_eq(enemy.attack.startup_frames, DATA.ricochet_startup)


func test_casca_fechada_so_abre_as_costas() -> void:
	var enemy: EnemyCube = await _mutated(BRUTE, Vector3(0, 0, -20))
	await wait_physics_frames(60)
	var life: Damageable = _life(enemy)
	var front: Vector3 = life.guard
	assert_true(life.blocks(-front))
	assert_true(life.blocks(front.cross(Vector3.UP)), "de lado")
	assert_false(life.blocks(front), "pelas costas")


func test_olho_duplo_atira_duas_vezes() -> void:
	_agent.damageable.revive(1000.0)
	var enemy: EnemyCube = await _mutated(SHOOTER, Vector3(0, 0, -7))
	await wait_until(func() -> bool: return _agent.damageable.health < 1000.0, 4.0)
	await wait_physics_frames(DATA.second_shot_frames + 6)
	assert_eq(_agent.damageable.health, 1000.0 - enemy.attack.damage * 2.0)


func test_raizes_prendem_dois_e_soltam_os_dois() -> void:
	var near: AgentCube = _add_agent(Vector3(1.2, 0, 0))
	var binder: EnemyBinder = (await _mutated(BINDER, Vector3(0, 0, -8))) as EnemyBinder
	await wait_until(func() -> bool: return not binder.prisoners().is_empty(), 5.0)
	assert_eq(binder.prisoners().size(), 2)
	_life(binder).take_hit(PISTOL, Vector3.FORWARD, Vector3.ZERO)
	assert_false(near.bind.is_held() or _agent.bind.is_held())


func test_primeira_mutacao_para_o_jogo_e_a_segunda_nao() -> void:
	var camera: IsoCamera = IsoCamera.new()
	add_child_autofree(camera)
	camera.make_current()
	var enemy: EnemyCube = _spawn(GRUNT, Vector3(20, 0, 0))
	enemy.mutate()
	assert_true(get_tree().paused)
	assert_true(camera.is_focused())
	for i: int in DATA.focus_frames + 2:
		await get_tree().physics_frame
	assert_false(get_tree().paused)
	assert_gt(enemy.mutation._roar_left, DATA.roar_frames - 5, "a janela começa depois do foco")
	_spawn(GRUNT, Vector3(24, 0, 0)).mutate()
	assert_false(get_tree().paused)


func test_mutante_removido_no_foco_nao_trava_o_jogo() -> void:
	var camera: IsoCamera = IsoCamera.new()
	add_child_autofree(camera)
	camera.make_current()
	var enemy: EnemyCube = _spawn(GRUNT, Vector3(20, 0, 0))
	enemy.mutate()
	enemy.free()
	assert_false(get_tree().paused)
	assert_false(camera.is_focused())
