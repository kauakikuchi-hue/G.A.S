extends GutTest
## O laser sai do corpo e acaba onde bate; o aviso cobre exatamente a área do golpe.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const CHARGER: PackedScene = preload("res://enemies/enemy_charger.tscn")

var _agent: AgentCube


func before_each() -> void:
	_box(Vector3(0, -0.5, 0), Vector3(60, 1, 60))
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)
	_agent.set_physics_process(false)


func _box(at: Vector3, size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	add_child_autofree(body)


func _spawn(scene: PackedScene, at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	return enemy


func _aiming(at: Vector3) -> EnemyShooter:
	var shooter: EnemyShooter = _spawn(SHOOTER, at) as EnemyShooter
	await wait_until(shooter.is_attacking, 4.0)
	await wait_physics_frames(3)
	return shooter


func test_o_laser_sai_do_corpo_e_acaba_no_alvo() -> void:
	var shooter: EnemyShooter = await _aiming(Vector3(0, 0, -6))
	var ends: Array[Vector3] = shooter.laser().ends()
	var model: EnemyModel = shooter.get_node("Model") as EnemyModel
	assert_lt(ends[0].distance_to(model.muzzle()), 0.15, "sai dos olhos")
	assert_lt(ends[0].distance_to(shooter.middle()), 1.0)
	assert_lt(Vector2(ends[1].x, ends[1].z).length(), 0.8, "encosta no agente")


func test_travado_a_parede_que_aparece_corta_o_laser() -> void:
	var shooter: EnemyShooter = await _aiming(Vector3(0, 0, -6))
	await wait_until(shooter.is_locked, 3.0)
	_box(Vector3(0, 1, -3), Vector3(6, 3, 0.4))
	await wait_physics_frames(3)
	assert_almost_eq(shooter.laser().ends()[1].z, -3.2, 0.05)


func test_o_rastro_some_sozinho() -> void:
	var shooter: EnemyShooter = await _aiming(Vector3(0, 0, -6))
	assert_true(shooter.laser().beam.visible)
	await wait_physics_frames(shooter.attack.startup_frames + 40)
	assert_false(shooter.laser().beam.visible)


## Meio centímetro para dentro da borda apanha; meio para fora, não.
func test_a_borda_do_circulo_e_o_limite_do_golpe() -> void:
	var brute: EnemyCube = _spawn(BRUTE, Vector3(0, 0, -2.6))
	await wait_until(brute.is_attacking, 4.0)
	var warning: GroundWarning = brute.get_node("Warning") as GroundWarning
	var radius: float = warning.area().x * 0.5
	var center: Vector3 = Vector3(warning.global_position.x, 0.0, warning.global_position.z)
	for turn: float in [0.0, 1.1, 2.9, 4.6]:
		var way: Vector3 = Vector3(sin(turn), 0.0, cos(turn))
		assert_true(brute._reaches(center + way * (radius - 0.005)))
		assert_false(brute._reaches(center + way * (radius + 0.005)))


func test_a_borda_da_faixa_e_o_limite_do_golpe() -> void:
	var charger: EnemyCube = _spawn(CHARGER, Vector3(0, 0, -5))
	await wait_until(charger.is_attacking, 4.0)
	var warning: GroundWarning = charger.get_node("Warning") as GroundWarning
	assert_almost_eq(warning.area().x, charger.attack.lane_width, 0.001)
	await wait_until(
		func() -> bool: return charger.attack_frame() >= charger.attack.startup_frames, 3.0
	)
	var side: Vector3 = warning.global_basis.x.normalized() * warning.area().x * 0.5
	var back: Vector3 = warning.global_basis.z.normalized() * (warning.area().y * 0.5 - 0.1)
	var start: Vector3 = warning.global_position + back
	assert_true(charger._reaches(start + side * 0.99))
	assert_false(charger._reaches(start + side * 1.01))


## A folha passa da área só o bastante para a sombra de fora.
func test_a_folha_tem_folga_em_volta_da_area() -> void:
	var warning: GroundWarning = GroundWarning.new()
	add_child_autofree(warning)
	warning.show_lane(Vector3.ZERO, Vector3.FORWARD, 5.0, 1.5)
	assert_eq(warning.area(), Vector2(1.5, 5.0))
	var sheet: Vector2 = (warning.mesh as PlaneMesh).size
	assert_eq(sheet, Vector2(1.5, 5.0) + Vector2.ONE * GroundWarning.MARGIN * 2.0)
	assert_almost_eq(warning.global_position.z, -2.5, 0.001)
