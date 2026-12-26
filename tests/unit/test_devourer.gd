extends GutTest
## Devorador: fome, refeição, traços copiados e o mini-chefe.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")
const CHARGER: PackedScene = preload("res://enemies/enemy_charger.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const BINDER: PackedScene = preload("res://enemies/enemy_binder.tscn")
const DEVOURER: PackedScene = preload("res://enemies/enemy_devourer.tscn")
const ROOM: PackedScene = preload("res://levels/test_room.tscn")
const PISTOL: AttackData = preload("res://data/attack_pistol.tres")
const HEAVY: AttackData = preload("res://data/attack_heavy.tres")
const DATA: DevourerData = preload("res://data/devourer.tres")

var _agent: AgentCube
var _eater: EnemyDevourer


func before_each() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	shape.shape = box
	body.position.y = -0.5
	body.add_child(shape)
	add_child_autofree(body)
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)
	_agent.damageable.revive(5000.0)
	_eater = _spawn(DEVOURER, Vector3(0, 0, -20)) as EnemyDevourer


func after_each() -> void:
	get_tree().paused = false


func _spawn(scene: PackedScene, pos: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	enemy._spawn_left = 0
	return enemy


func _life(enemy: EnemyCube) -> Damageable:
	return enemy.get_node("Damageable") as Damageable


## Presa ferida ao lado dele.
func _hurt(scene: PackedScene) -> EnemyCube:
	var prey: EnemyCube = _spawn(scene, _eater.global_position + Vector3(1.6, 0, 0))
	_life(prey).health = _life(prey).max_health * 0.5
	return prey


## Come na hora, sem esperar os três segundos.
func _feed(scene: PackedScene) -> void:
	_eater._rest = 0
	_eater._begin_meal(_hurt(scene))
	_eater._meal_left = 1
	await wait_physics_frames(3)


func _make_boss() -> void:
	_eater.mutation.unstoppable = true
	_eater.mutate()
	await wait_until(_eater.is_boss, 3.0)
	assert_true(_eater.is_boss())


func test_so_come_mutante_ferido() -> void:
	var prey: EnemyCube = _spawn(GRUNT, _eater.global_position + Vector3(1.6, 0, 0))
	assert_null(_eater._find_prey())
	_life(prey).health = 10.0
	assert_eq(_eater._find_prey(), prey)


func test_refeicao_leva_tres_segundos_cura_e_cresce() -> void:
	_life(_eater).health = 40.0
	var size: float = _eater.stats.body_size.x
	var full: float = _life(_eater).max_health
	var money: int = _eater.stats.money
	var prey: EnemyCube = _hurt(GRUNT)
	await wait_until(_eater.is_eating, 1.0)
	assert_true(prey.is_staggered())
	await wait_physics_frames(DATA.meal_frames - 20)
	assert_eq(_eater.meals(), 0)
	await wait_physics_frames(40)
	assert_eq(_eater.meals(), 1)
	assert_gt(_life(_eater).health, 40.0)
	assert_gt(_life(_eater).max_health, full)
	assert_gt(_eater.stats.body_size.x, size)
	assert_gt(_eater.stats.money, money)


func test_golpe_pesado_interrompe_e_tiro_nao() -> void:
	var prey: EnemyCube = _hurt(GRUNT)
	await wait_until(_eater.is_eating, 1.0)
	_life(_eater).take_hit(PISTOL, Vector3.BACK, Vector3.ZERO)
	assert_true(_eater.is_eating())
	_life(_eater).take_hit(HEAVY, Vector3.BACK, Vector3.ZERO)
	assert_false(_eater.is_eating())
	assert_true(prey.is_alive())
	await wait_physics_frames(60)
	assert_false(_eater.is_eating(), "espera antes de tentar de novo")


func test_finalizar_a_presa_deixa_ele_sem_nada() -> void:
	var prey: EnemyCube = _hurt(GRUNT)
	await wait_until(_eater.is_eating, 1.0)
	var kill: AttackData = AttackData.new()
	kill.damage = 999.0
	_life(prey).take_hit(kill, Vector3.BACK, Vector3.ZERO)
	await wait_physics_frames(10)
	assert_true(_eater.is_eating(), "come o caído também")
	assert_true(prey.life.is_fallen())
	prey.life.finish()
	await wait_physics_frames(3)
	assert_false(_eater.is_eating())
	assert_eq(_eater.meals(), 0)


func test_copia_o_traco_de_cada_presa() -> void:
	await _feed(BRUTE)
	assert_eq(_eater.stats.guard_deg, DATA.guard_deg)
	assert_not_null(_eater.plate)
	await _feed(SHOOTER)
	assert_eq(_eater._attacks.size(), 2)
	_eater._meals = 0
	await _feed(CHARGER)
	assert_eq(_eater._attacks.size(), 3)
	_eater._meals = 0
	await _feed(BINDER)
	assert_true(_eater._grips)
	var speed: float = _eater.stats.move_speed
	_eater._meals = 0
	await _feed(GRUNT)
	assert_gt(_eater.stats.move_speed, speed)


func test_cuspe_cai_onde_o_agente_estava() -> void:
	await _feed(SHOOTER)
	_eater._attacks = [_eater._traits[0]]
	_eater.start_with_attack(0)
	_agent.global_position = _eater.global_position + Vector3(0, 0, 8)
	await wait_until(_eater.is_attacking, 2.0)
	var gap: Vector3 = _eater.strike_center() - _agent.global_position
	assert_lt(Vector2(gap.x, gap.z).length(), 0.5)
	await wait_physics_frames(_eater.attack.startup_frames + 4)
	assert_lt(_agent.damageable.health, 5000.0)
	assert_gt(_eater.global_position.distance_to(_agent.global_position), 5.0)


func test_tres_refeicoes_viram_mini_chefe_e_ninguem_corta() -> void:
	for i: int in DATA.meals_to_boss:
		await _feed(GRUNT)
	assert_true(_eater.mutation.is_roaring())
	_life(_eater).take_hit(HEAVY, Vector3.BACK, Vector3.ZERO)
	assert_true(_eater.mutation.is_roaring())
	await wait_until(_eater.is_boss, 3.0)
	assert_eq(_life(_eater).max_health, DATA.boss_health)
	assert_not_null(_eater.get_node("PostureBar"))
	assert_eq(EnemyMutation.alive_in(get_tree()), 0, "não gasta vaga de mutado")


func test_postura_quebra_com_pesado_e_pelas_costas() -> void:
	await _make_boss()
	var front: Vector3 = -_eater._body.global_basis.z.normalized()
	_life(_eater).take_hit(PISTOL, -front, Vector3.ZERO)
	assert_eq(_eater.posture.ratio(), 0.0, "tiro de frente não conta")
	_life(_eater).take_hit(PISTOL, front, Vector3.ZERO)
	assert_gt(_eater.posture.ratio(), 0.0)
	for i: int in 5:
		_life(_eater).take_hit(HEAVY, -front, Vector3.ZERO)
	assert_true(_eater.is_kneeling())
	await wait_physics_frames(30)
	assert_false(_eater.is_attacking())
	await wait_physics_frames(DATA.kneel_frames)
	assert_false(_eater.is_kneeling())


func test_metade_da_vida_troca_os_golpes() -> void:
	await _make_boss()
	assert_true(_eater._attacks.has(DATA.phase_one[0]))
	_life(_eater).health = DATA.boss_health * 0.45
	await wait_physics_frames(3)
	assert_false(_eater._attacks.has(DATA.phase_one[0]))
	for move: AttackData in DATA.phase_two:
		assert_true(_eater._attacks.has(move))


func test_pune_quem_recarrega_ou_ajuda_na_frente() -> void:
	await _make_boss()
	var front: Vector3 = -_eater._body.global_basis.z.normalized()
	_agent.global_position = _eater.global_position + front * 6.0
	assert_false(_eater._punish_careless())
	_agent.last_aid_frame = SimClock.now()
	assert_true(_eater._punish_careless())
	assert_eq(_eater.attack, DATA.punish)
	_eater._end_attack()
	_agent.global_position = _eater.global_position - front * 6.0
	_agent.last_aid_frame = SimClock.now()
	assert_false(_eater._punish_careless(), "pelas costas não vê")


func test_numeros_do_mini_chefe_seguem_o_gdd() -> void:
	var strong: Array[AttackData] = DATA.phase_one + DATA.phase_two
	var mortal: float = 0.0
	for move: AttackData in strong:
		assert_gte(move.startup_frames, 48, "golpe forte avisa 0,8 s")
		assert_gte(move.recovery_frames, 30, "abertura de 0,5 s")
		mortal = maxf(mortal, move.damage)
	assert_gte(mortal, 60.0)
	for move: AttackData in DATA.combo + [DATA.punish, DATA.spit]:
		assert_gte(move.startup_frames, 20, "0,34 s no mínimo")
	assert_gt(DATA.endings.size(), 1)
	assert_gte(DATA.combo[-1].recovery_frames, 30)


func test_entra_uma_vez_por_missao_sem_aumentar_o_grupo() -> void:
	var waves: WaveData = load("res://data/waves.tres")
	assert_lte(waves.devourer_wave, waves.mission_waves)
	var room: Node = ROOM.instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	var total: int = 0
	for number: int in range(1, waves.mission_waves + 1):
		director._plan.clear()
		director._make_plan(number)
		assert_eq(director._plan.size(), waves.total_at(number + director._wave_offset))
		for entry: Dictionary in director._plan:
			total += int(entry["scene"] == director.devourer)
	assert_eq(total, 1)
	director._plan.clear()


func test_treino_ja_entra_crescido() -> void:
	var group: Array[EnemyCube] = [_eater]
	for i: int in 5:
		group.append(_spawn(GRUNT, Vector3(i * 2, 0, -30)))
	_eater.feast(group)
	assert_eq(_eater.meals(), DATA.meals_to_boss)
	assert_true(_eater.mutation.is_roaring())
	assert_true(group[-1].is_alive())


func test_equipe_e_ultimo_mutante_caem_juntos_e_a_loja_nao_abre() -> void:
	var room: Node = ROOM.instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	await wait_until(func() -> bool: return director.alive_count() > 0, 3.0)
	var last: EnemyCube = director._alive[0]
	director._fail()
	director._on_enemy_died(last)
	assert_true(director.leaving)
	assert_false((room.get_node("Shop") as Shop).is_open())
	director.set_physics_process(false)


func test_prefere_o_caido_e_come_ate_o_fim() -> void:
	var weak: EnemyCube = _hurt(GRUNT)
	var fallen: EnemyCube = _spawn(GRUNT, _eater.global_position + Vector3(-2.5, 0, 0))
	await wait_physics_frames(2)
	fallen.life.health = 1.0
	fallen.life.take_hit(HEAVY, Vector3.ZERO, Vector3.ZERO)
	assert_eq(_eater._find_prey(), fallen)
	_eater._begin_meal(fallen)
	var left: int = fallen.fall.left
	await wait_physics_frames(20)
	assert_eq(fallen.fall.left, left, "a contagem espera a refeição")
	_eater.global_position = fallen.global_position + Vector3(1, 0, 0)
	_eater._meal_left = 1
	await wait_physics_frames(3)
	assert_eq(_eater.meals(), 1)
	assert_false(fallen.life.is_fallen())
	assert_true(is_instance_valid(weak))


func test_mini_chefe_levanta_com_pouca_vida() -> void:
	await _make_boss()
	_life(_eater).health = 1.0
	_life(_eater).take_hit(HEAVY, Vector3.ZERO, Vector3.ZERO)
	assert_true(_eater.life.is_fallen())
	assert_eq(_eater.fall.total, DATA.boss_down_frames)
	assert_eq(_eater.stats.rise_health, DATA.boss_rise_health)


## Corpo alto em patas curtas: caído, ele fica tombado de lado, e não de pé.
func test_caido_ele_tomba_de_lado() -> void:
	_eater.life.health = 1.0
	_eater.life.take_hit(PISTOL, Vector3.FORWARD, _eater.global_position)
	assert_true(_eater.life.is_fallen())
	await wait_physics_frames(60)
	var skeleton: Skeleton3D = _eater.find_children("*", "Skeleton3D", true, false)[0]
	var bone: int = skeleton.find_bone("tripo__Spine_0")
	var turned: Basis = (
		skeleton.get_bone_global_pose(bone).basis
		* skeleton.get_bone_global_rest(bone).basis.inverse()
	)
	assert_lt((turned * Vector3.UP).normalized().y, 0.4)
