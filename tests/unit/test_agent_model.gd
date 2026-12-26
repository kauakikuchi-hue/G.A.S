extends GutTest
## O corpo animado só observa o agente: mostra a pose certa e não muda nenhuma regra.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _agent: AgentCube
var _model: AgentModel
var _look: AgentLook


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60, 0.2, 60)
	shape.shape = box
	shape.position.y = -0.1
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)
	_look = _agent.get_node("Model") as AgentLook
	_model = _look.model()


func test_cada_numero_veste_o_seu_corpo() -> void:
	var cube: Node3D = _agent.get_node("Body/Mesh")
	var seen: Array[String] = []
	for number: int in range(1, 6):
		_agent.become_number(number)
		await wait_physics_frames(2)
		assert_true(_look.is_shown())
		assert_false(cube.visible)
		seen.append(_look.model().scene_file_path)
	for number: int in range(1, 6):
		assert_string_contains(seen[number - 1], "agent_%d.tscn" % number)
	assert_eq(_look.find_children("*", "AnimationTree", true, false).size(), 1)


func test_tiro_sai_do_cano_na_direcao_da_mira() -> void:
	for number: int in range(1, 6):
		_agent.become_number(number)
		await wait_physics_frames(2)
		(_agent.get_node("Aim") as AgentAim).forced_direction = Vector3.RIGHT
		_agent.shot.begin_aim()
		await wait_physics_frames(20)
		var from: Vector3 = _look.muzzle_position() - _agent.global_position
		assert_gt(from.x, 0.35, str(number))
		assert_almost_eq(from.z, 0.0, 0.3, str(number))
		_agent.shot.cancel()


func test_parado_e_correndo() -> void:
	await wait_physics_frames(3)
	assert_eq(_model.base_animation(), "idle")
	_agent.move_intent = Vector3.RIGHT
	await wait_physics_frames(20)
	assert_eq(_model.base_animation(), "run")


func test_modelo_olha_para_onde_o_agente_vira() -> void:
	_agent.face_now(Vector3.RIGHT)
	await wait_physics_frames(2)
	assert_almost_eq(_model.global_basis.z.normalized().dot(Vector3.RIGHT), 1.0, 0.01)


func test_cada_golpe_da_sequencia_tem_a_sua_animacao() -> void:
	var attack: AgentAttack = _agent.get_node("Attack")
	var seen: Array[String] = []
	for i: int in 3:
		attack.request()
		await wait_physics_frames(3)
		while attack.get_combo_index() != i:
			await wait_physics_frames(1)
		await wait_physics_frames(1)
		seen.append(_model.base_animation())
	assert_eq(seen, ["attack_light_1", "attack_light_2", "attack_heavy"] as Array[String])


func test_animacao_do_golpe_dura_o_mesmo_que_o_golpe() -> void:
	var player: AnimationPlayer = _model.get_node("Rig/AnimationPlayer")
	var attack: AgentAttack = _agent.get_node("Attack")
	var combo: Array[AttackData] = [attack.attack]
	combo.append_array(attack.follow_ups)
	for i: int in combo.size():
		var data: AttackData = combo[i]
		var frames: int = data.startup_frames + data.active_frames + data.recovery_frames
		var length: float = player.get_animation(AgentModel.COMBO[i]).length * 60.0
		assert_almost_eq(length, float(frames), 1.1, AgentModel.COMBO[i])


func test_mira_e_tiro_usam_so_o_tronco() -> void:
	_agent.shot.begin_aim()
	_agent.move_intent = Vector3.RIGHT
	await wait_physics_frames(12)
	assert_eq(_model.base_animation(), "run_aim")
	assert_eq(_model.upper_animation(), "aim")
	_agent.shot.release()
	await wait_physics_frames(2)
	assert_eq(_model.upper_animation(), "shoot")


func test_queda_espera_o_socorro_ou_morre() -> void:
	_agent.waits_for_medic = true
	_agent.damageable.take_hit(_deadly(), Vector3.RIGHT, Vector3.ZERO)
	await wait_physics_frames(12)
	assert_eq(_model.base_animation(), "downed")
	_agent.waits_for_medic = false
	await wait_physics_frames(2)
	assert_eq(_model.base_animation(), "death")


## De joelhos é quem ainda pode ser levantado. Acabou o prazo ou o médico: morto no chão.
func test_sem_socorro_possivel_deita_morto() -> void:
	_agent.waits_for_medic = true
	_agent.down_clock = DownClock.new(load("res://data/squad.tres") as SquadData)
	_agent.damageable.take_hit(_deadly(), Vector3.RIGHT, Vector3.ZERO)
	_agent.down_clock.fall()
	await wait_physics_frames(12)
	assert_eq(_model.base_animation(), "downed")
	_agent.down_clock.give_up()
	await wait_physics_frames(2)
	assert_eq(_model.base_animation(), "death")


func test_dano_da_um_tranco_que_nao_prende() -> void:
	var hit: AttackData = AttackData.new()
	hit.damage = 1.0
	_agent.damageable.take_hit(hit, Vector3.RIGHT, Vector3.ZERO)
	await wait_physics_frames(hit.hitstop_frames + 4)
	assert_eq(_model.upper_animation(), "hurt")
	(_agent.get_node("Attack") as AgentAttack).request()
	await wait_physics_frames(6)
	assert_eq(_model.upper_animation(), "")


func test_quadril_vira_no_maximo_de_lado() -> void:
	for deg: int in range(-180, 181, 15):
		var hips: Dictionary = AgentModel.hip_turn(deg_to_rad(deg), false)
		assert_lte(absf(hips["turn"]), deg_to_rad(100.1), str(deg))
	assert_true(AgentModel.hip_turn(PI, false)["backwards"])
	assert_almost_eq(float(AgentModel.hip_turn(PI, false)["turn"]), 0.0, 0.001)
	assert_false(AgentModel.hip_turn(0.0, true)["backwards"])


func _deadly() -> AttackData:
	var hit: AttackData = AttackData.new()
	hit.damage = 10000.0
	return hit


func test_animacao_guarda_os_60_quadros_por_segundo() -> void:
	# O Godot importa a 30 por padrão e emenda em linha reta: o movimento parece travar.
	for number: int in range(1, 6):
		_agent.become_number(number)
		await wait_physics_frames(2)
		var players: Array[Node] = _look.find_children("*", "AnimationPlayer", true, false)
		var run: Animation = (players[0] as AnimationPlayer).get_animation("run")
		var most: int = 0
		for track: int in run.get_track_count():
			most = maxi(most, run.track_get_key_count(track))
		assert_gt(most, roundi(run.length * 60.0) - 3, str(number))
