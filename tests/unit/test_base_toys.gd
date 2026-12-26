extends GutTest
## O que funciona na base além das telas: estande de tiro e banheiro.

const TRAINING: PackedScene = preload("res://levels/base/rooms/training.tscn")
const WASHROOM: PackedScene = preload("res://levels/base/rooms/washroom.tscn")
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _old_path: String = TrophyBook.path


func before_each() -> void:
	TrophyBook.path = "user://test_toys.json"
	TrophyBook.clear()


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TrophyBook.path))
	TrophyBook.path = _old_path
	TrophyBook.clear()


func _range() -> ShootingRange:
	var room: Node3D = TRAINING.instantiate() as Node3D
	add_child_autofree(room)
	return room.get_node("Range") as ShootingRange


## Agente desarmado, como o clube deixa todos.
func _agent(at: Vector3) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate() as AgentCube
	agent.is_player = true
	agent.position = at
	add_child_autofree(agent)
	Lobby.disarm(agent)
	return agent


func _can_shoot(agent: AgentCube) -> bool:
	return agent.get_node("Shot").process_mode != Node.PROCESS_MODE_DISABLED


func test_arma_so_funciona_atras_do_balcao() -> void:
	var stand: ShootingRange = _range()
	var agent: AgentCube = _agent(stand.middle() + Vector3(0.0, 0.0, 30.0))
	await wait_physics_frames(2)
	assert_false(_can_shoot(agent), "longe do estande ninguem atira")
	agent.global_position = stand.middle()
	await wait_physics_frames(2)
	assert_true(_can_shoot(agent), "atras do balcao a arma funciona")
	assert_true((agent.get_node("AimMarker") as Node3D).visible)
	agent.global_position = stand.middle() + Vector3(0.0, 0.0, 30.0)
	await wait_physics_frames(2)
	assert_false(_can_shoot(agent), "saiu, guardou")
	assert_false((agent.get_node("AimMarker") as Node3D).visible)
	assert_eq(agent.get_node("Attack").process_mode, Node.PROCESS_MODE_DISABLED)


func test_bala_do_treino_volta_para_o_agente() -> void:
	var stand: ShootingRange = _range()
	var agent: AgentCube = _agent(stand.middle())
	var shot: AgentShot = agent.get_node("Shot") as AgentShot
	shot.magazine.rounds = 3
	shot.magazine.reserve = 5
	await wait_physics_frames(2)
	shot.magazine.rounds = 0
	shot.magazine.reserve = 0
	await wait_physics_frames(2)
	assert_true(shot.magazine.has_reserve(), "no estande a municao nao acaba")
	agent.global_position = stand.middle() + Vector3(0.0, 0.0, 30.0)
	await wait_physics_frames(2)
	assert_eq(shot.magazine.rounds, 3)
	assert_eq(shot.magazine.reserve, 5)


func test_ninguem_se_fere_no_estande() -> void:
	var stand: ShootingRange = _range()
	var agent: AgentCube = _agent(stand.middle())
	await wait_physics_frames(2)
	assert_false(agent.damageable.can_be_hit())


func test_tiro_de_verdade_derruba_o_alvo() -> void:
	var stand: ShootingRange = _range()
	var target: RangeTarget = stand.targets[0]
	var spot: Vector3 = Vector3(target.global_position.x, 0.0, stand.middle().z)
	var agent: AgentCube = _agent(spot)
	await wait_physics_frames(3)
	var aim: AgentAim = agent.get_node("Aim") as AgentAim
	var hit: Dictionary = aim.cast(Vector3.FORWARD, 30.0)
	assert_eq(hit.get("collider"), target, "o balcao nao pode parar a bala")
	assert_eq(aim.find_target(), target, "a mira automatica acha o alvo")


func test_alvo_deita_e_levanta_sozinho() -> void:
	var stand: ShootingRange = _range()
	var target: RangeTarget = stand.targets[0]
	assert_true(target.is_up())
	_hit(target)
	assert_false(target.is_up())
	assert_eq(stand.hits(), 1)
	_hit(target)
	assert_eq(stand.hits(), 1, "alvo deitado nao conta de novo")
	await wait_physics_frames(RangeTarget.DOWN_FRAMES + 2)
	assert_true(target.is_up())


func test_placar_guarda_a_melhor_rodada() -> void:
	var stand: ShootingRange = _range()
	_hit(stand.targets[0])
	_hit(stand.targets[1])
	stand.end_round()
	assert_eq(TrophyBook.count(ShootingRange.BEST), 2)
	assert_eq(stand.hits(), 2, "o resultado fica no placar")
	_hit(stand.targets[2])
	assert_eq(stand.hits(), 1, "a rodada nova comeca do zero")
	stand.end_round()
	assert_eq(TrophyBook.count(ShootingRange.BEST), 2)


func _hit(target: RangeTarget) -> void:
	var life: Damageable = target.get_node("Damageable") as Damageable
	life.take_hit(AttackData.new(), Vector3.FORWARD, target.global_position)


func test_descarga_ferve_o_chuveiro_e_passa() -> void:
	var room: Node3D = WASHROOM.instantiate() as Node3D
	add_child_autofree(room)
	var gag: WashroomGag = room.get_node("Gag") as WashroomGag
	assert_false(gag.is_scalding())
	(room.get_node("Spots/Flush") as InteractSpot).used.emit(null)
	assert_false(gag.is_scalding(), "a agua quente demora a chegar pelo cano")
	await wait_seconds(WashroomGag.TRAVEL + 0.3)
	assert_true(gag.is_scalding())
	(room.get_node("Spots/Flush") as InteractSpot).used.emit(null)
	await wait_seconds(WashroomGag.SCALD + 0.4)
	assert_false(gag.is_scalding(), "uma descarga por vez, e passa")


func test_quem_bate_na_porta_ouve_a_resposta() -> void:
	var room: Node3D = WASHROOM.instantiate() as Node3D
	add_child_autofree(room)
	var gag: WashroomGag = room.get_node("Gag") as WashroomGag
	watch_signals(gag)
	(room.get_node("Spots/Knock") as InteractSpot).used.emit(null)
	assert_signal_not_emitted(gag, "answered")
	await wait_seconds(2.6)
	assert_signal_emit_count(gag, "answered", 1)


func test_boneco_parado_veste_a_roupa_do_proprio_numero() -> void:
	var figure: StillFigure = StillFigure.new()
	figure.body = "res://agents/agent_3/agent_3.tscn"
	add_child_autofree(figure)
	var worn: Array[String] = []
	for node: Node in figure.find_children("agente*", "MeshInstance3D", true, false):
		var look: BaseMaterial3D = (node as MeshInstance3D).get_active_material(0) as BaseMaterial3D
		if look and look.albedo_texture:
			worn.append(look.albedo_texture.resource_path)
	assert_has(
		worn, "res://agents/agent_3/agent_3_skin.jpg", "o 3 nao pode sair com o capacete do 1"
	)


func test_estatua_de_metal_mostra_o_relevo_do_proprio_corpo() -> void:
	for body: String in ["res://enemies/models/tanque.glb", "res://agents/agent_1/agent_1.tscn"]:
		var figure: StillFigure = StillFigure.new()
		figure.body = body
		add_child_autofree(figure)
		figure.paint(TrophyStand.WON)
		var checked: int = 0
		for node: Node in figure.find_children("*", "MeshInstance3D", true, false):
			var part: MeshInstance3D = node as MeshInstance3D
			var own: BaseMaterial3D = part.mesh.surface_get_material(0) as BaseMaterial3D
			var cast: ShaderMaterial = part.material_override as ShaderMaterial
			assert_not_null(cast, part.name)
			if own and own.normal_texture:
				checked += 1
				assert_eq(cast.get_shader_parameter(&"relief"), own.normal_texture, part.name)
		assert_gt(checked, 0, "%s tem relevo" % body)
