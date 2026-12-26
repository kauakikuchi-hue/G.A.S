extends GutTest
## Mira automática, laser e fogo amigo.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const DUMMY: PackedScene = preload("res://enemies/training_dummy.tscn")

var _agent: AgentCube


func before_each() -> void:
	_box(Vector3(0, -0.1, 0), Vector3(40, 0.2, 40))
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)


func _box(pos: Vector3, box_size: Vector3) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = box_size
	shape.shape = box
	body.add_child(shape)
	body.position = pos
	add_child_autofree(body)


func _dummy(pos: Vector3) -> TrainingDummy:
	var d: TrainingDummy = DUMMY.instantiate()
	d.position = pos
	add_child_autofree(d)
	return d


func _ally(pos: Vector3) -> AgentCube:
	var a: AgentCube = AGENT.instantiate()
	a.is_player = false
	a.position = pos
	add_child_autofree(a)
	return a


func _shot() -> AgentShot:
	return _agent.get_node("Shot") as AgentShot


func _aim() -> AgentAim:
	return _agent.get_node("Aim") as AgentAim


func _health(who: Node) -> float:
	return (who.get_node("Damageable") as Damageable).health


func test_escolhe_perto_e_a_frente_e_ignora_longe() -> void:
	var s: AimSettings = AimSettings.new()
	var f: Vector3 = Vector3.FORWARD
	var near_far: Array[Vector3] = [Vector3(0, 0, -6), Vector3(0, 0, -3)]
	assert_eq(AutoAim.pick(Vector3.ZERO, f, near_far, s), 1)
	var front_back: Array[Vector3] = [Vector3(0, 0, 3), Vector3(0, 0, -4)]
	assert_eq(AutoAim.pick(Vector3.ZERO, f, front_back, s), 1)
	var too_far: Array[Vector3] = [Vector3(0, 0, -11)]
	assert_eq(AutoAim.pick(Vector3.ZERO, f, too_far, s), -1)


func test_mira_ignora_aliado_e_alvo_atras_da_parede() -> void:
	_ally(Vector3(0, 0, -2))
	_dummy(Vector3(5, 0, 0))
	_box(Vector3(3, 0.75, 0), Vector3(0.5, 1.5, 4))
	await wait_physics_frames(2)
	assert_null(_aim().find_target())
	var seen: TrainingDummy = _dummy(Vector3(0, 0, 6))
	await wait_physics_frames(2)
	assert_eq(_aim().find_target(), seen)


func test_toque_rapido_mostra_o_laser_antes_do_tiro() -> void:
	var d: TrainingDummy = _dummy(Vector3(4, 0, 0))
	await wait_physics_frames(2)
	_shot().begin_aim()
	_shot().release()
	await wait_physics_frames(_shot().shot.startup_frames - 4)
	assert_true(_shot().is_aiming())
	assert_eq(d.hits_taken, 0)
	await wait_physics_frames(8)
	assert_eq(d.hits_taken, 1)


func test_segurar_nao_atira() -> void:
	var d: TrainingDummy = _dummy(Vector3(4, 0, 0))
	await wait_physics_frames(2)
	_shot().begin_aim()
	await wait_physics_frames(40)
	assert_true(_shot().is_aiming())
	assert_eq(d.hits_taken, 0)


func test_fogo_amigo_avisa_e_fere_quem_esta_na_linha() -> void:
	var d: TrainingDummy = _dummy(Vector3(6, 0, 0))
	var ally: AgentCube = _ally(Vector3(3, 0, 0))
	var marker: AgentMarker = ally.get_node("Marker")
	await wait_physics_frames(2)
	_shot().begin_aim()
	await wait_physics_frames(5)
	assert_true(marker.is_in_fire_line(), "aliado na linha é avisado")
	_shot().release()
	await wait_physics_frames(15)
	assert_eq(_health(ally), 100.0 - _shot().shot.damage)
	assert_eq(d.hits_taken, 0, "o tiro para no aliado")
	assert_false(marker.is_in_fire_line())


## A IA só atira sem amigo na linha; o desvio sorteado do fuzil não pode desfazer isso.
func test_desvio_do_aliado_da_ia_nao_fere_amigo() -> void:
	var gun: WeaponData = load("res://data/weapon_rifle.tres")
	var ally: AgentCube = _ally(Vector3(0.6, 0, -5))
	await wait_physics_frames(2)
	var shot: AgentShot = _shot()
	shot.magazine.data = gun
	shot.shot = gun.shot
	for driven: bool in [false, true]:
		_agent.driven = driven
		ally.damageable.revive(100000.0)
		for i: int in 150:
			shot.magazine.rounds = 5
			shot._fire(Vector3.FORWARD, _aim().cast(Vector3.FORWARD, gun.shot.reach))
		if driven:
			assert_lt(ally.damageable.health, 100000.0, "quem joga continua podendo ferir")
		else:
			assert_eq(ally.damageable.health, 100000.0)


func test_parede_segura_o_tiro() -> void:
	var d: TrainingDummy = _dummy(Vector3(0, 0, -5))
	_box(Vector3(0, 0.75, -3), Vector3(4, 1.5, 0.5))
	await wait_physics_frames(2)
	_shot().begin_aim()
	_shot().release()
	await wait_physics_frames(20)
	assert_eq(d.hits_taken, 0)


func test_golpe_vira_para_o_inimigo_perto() -> void:
	var d: TrainingDummy = _dummy(Vector3(1.2, 0, 0))
	await wait_physics_frames(2)
	(_agent.get_node("Attack") as AgentAttack).request()
	await wait_physics_frames(15)
	assert_eq(d.hits_taken, 1)


func test_botao_de_toque_segura_e_solta_a_acao() -> void:
	var b: TouchButton = TouchButton.new()
	b.action = &"shoot"
	b.size = Vector2(100, 100)
	add_child_autofree(b)
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.position = Vector2(50, 50)
	ev.pressed = true
	b._input(ev)
	assert_true(Input.is_action_pressed("shoot"))
	ev.pressed = false
	b._input(ev)
	assert_false(Input.is_action_pressed("shoot"))
