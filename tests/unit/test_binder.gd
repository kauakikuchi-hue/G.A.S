extends GutTest
## Controlador de grupo: prende, puxa quem está junto e solta ao apanhar.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const BINDER: PackedScene = preload("res://enemies/enemy_binder.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const PISTOL: AttackData = preload("res://data/attack_pistol.tres")

var _agent: AgentCube
var _binder: EnemyBinder


func before_each() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	_agent = _add_agent(Vector3.ZERO)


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


func _spawn(scene: PackedScene, pos: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	return enemy


func _catch() -> void:
	_binder = _spawn(BINDER, Vector3(0, 0, -7)) as EnemyBinder
	await wait_until(func() -> bool: return not _binder.prisoners().is_empty(), 5.0)


func _hurt_binder() -> void:
	var life: Damageable = _binder.get_node("Damageable")
	life.take_hit(PISTOL, Vector3.FORWARD, Vector3.ZERO)


func test_preso_nao_anda_nem_esquiva_mas_atira() -> void:
	await _catch()
	assert_true(_agent.bind.is_held())
	await wait_physics_frames(15)
	var before: Vector3 = _agent.global_position
	_agent.move_intent = Vector3.RIGHT
	(_agent.get_node("Dodge") as AgentDodge).request()
	await wait_physics_frames(20)
	assert_lt(_agent.global_position.distance_to(before), 0.1)
	assert_false(_agent.is_dodging())
	(_agent.get_node("Aim") as AgentAim).forced_direction = Vector3.FORWARD
	_agent.shot.begin_aim()
	_agent.shot.release()
	await wait_for_signal(_agent.shot.fired, 2.0)
	assert_false(_agent.bind.is_held(), "o próprio preso pode se soltar a tiro")


func test_acertar_o_controlador_solta_e_da_um_respiro() -> void:
	await _catch()
	_hurt_binder()
	assert_false(_agent.bind.is_held())
	assert_true(_binder.prisoners().is_empty())
	assert_false(_agent.bind.hold(_binder, 60), "não prende de novo na hora")
	await wait_physics_frames(AgentBind.FREE_FRAMES + 1)
	assert_true(_agent.bind.hold(_binder, 60))


func test_prisao_acaba_sozinha() -> void:
	await _catch()
	await wait_physics_frames(_binder.stats.hold_frames + 2)
	assert_false(_agent.bind.is_held())


func test_controlador_morto_solta() -> void:
	await _catch()
	_binder.free()
	await wait_physics_frames(2)
	assert_false(_agent.bind.is_held())
	assert_eq(_agent.bind.speed(), 1.0)


func test_quem_esta_junto_e_puxado_e_fica_lento() -> void:
	var near: AgentCube = _add_agent(Vector3(2.0, 0, 1.0))
	var far: AgentCube = _add_agent(Vector3(6.0, 0, 6.0))
	await _catch()
	await wait_physics_frames(10)
	assert_true(_agent.bind.is_held())
	assert_false(near.bind.is_held(), "um preso por vez")
	assert_eq(near.bind.speed(), AgentBind.SLOWED)
	assert_lt(near.global_position.length(), 2.1)
	assert_eq(far.bind.speed(), 1.0)
	assert_eq(far.damageable.health, 100.0)


func test_sair_do_circulo_travado_escapa() -> void:
	_binder = _spawn(BINDER, Vector3(0, 0, -7)) as EnemyBinder
	await wait_until(_binder.is_attacking, 4.0)
	await wait_physics_frames(_binder.attack.startup_frames - _binder.attack.lock_frames + 3)
	_agent.global_position = Vector3(4, 0, 0)
	await wait_physics_frames(_binder.attack.lock_frames + 5)
	assert_false(_agent.bind.is_held())
	assert_eq(_agent.damageable.health, 100.0)


func test_parede_solta_a_marca() -> void:
	_binder = _spawn(BINDER, Vector3(0, 0, -7)) as EnemyBinder
	await wait_until(_binder.is_attacking, 4.0)
	_box(Vector3(0, 0.55, -3), Vector3(6, 1.1, 0.9))
	await wait_physics_frames(3)
	assert_false(_binder.is_attacking())


func test_fragil_se_esconde_atras_do_tanque() -> void:
	var tank: EnemyCube = _spawn(BRUTE, Vector3(0, 0, -6))
	var shooter: EnemyCube = _spawn(SHOOTER, Vector3(5, 0, -6))
	await wait_physics_frames(2)
	tank.set_physics_process(false)
	var way: Vector3 = shooter.shelter(_agent.global_position)
	assert_gt(way.dot(Vector3(-5, 0, -2).normalized()), 0.9)
	shooter.global_position = Vector3(0, 0, -8)
	assert_eq(shooter.shelter(_agent.global_position), Vector3.ZERO, "já está no lugar")


func test_mutantes_preferem_quem_esta_preso() -> void:
	await _catch()
	assert_eq(_agent.skills.aggro_scale(), AgentSkills.HELD_AGGRO)


func test_reforco_entra_pelas_costas_e_a_onda_espera_por_ele() -> void:
	Session.clear()
	var room: Node = (load("res://levels/test_room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	director._start_wave(2)
	var extra: int = WaveData.count_at(director.data.flank, 2)
	assert_gt(extra, 0)
	var here: Vector3 = (room.get_node("Player") as AgentCube).global_position
	var hit: AttackData = AttackData.new()
	hit.damage = 9999.0
	hit.hitstop_frames = 0
	var fight: Vector3 = Vector3.ZERO
	for enemy: EnemyCube in director._alive.duplicate():
		if director._flank_wait == 0:
			fight = enemy.global_position - here
		(enemy.get_node("Damageable") as Damageable).take_hit(hit, Vector3.ZERO, Vector3.ZERO)
		(enemy as EnemyCube).life.finish()
	assert_eq(director.alive_count(), 0)
	assert_false((room.get_node("Shop") as Shop).is_open(), "a onda não acabou")
	assert_lt((director._flank_spot - here).normalized().dot(fight.normalized()), 0.1)
	await wait_physics_frames(WaveDirector.FLANK_WARNING + 2)
	assert_eq(director.alive_count(), extra)
	Session.clear()
