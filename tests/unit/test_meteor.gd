extends GutTest
## A chegada do Meteoro: a cena em órbita, a queda no mapa inteiro e o que sobra dele.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")
const STEP: float = 1.0 / 60.0

var _director: BunkerDirector


func after_each() -> void:
	get_tree().paused = false
	Casualties.vigil = false
	PathGrid.current = null


func _summon() -> HeroMeteor:
	seed(7)
	var room: Node = BUNKER.instantiate()
	(room.get_node("Player") as AgentCube).is_player = false
	_director = room.get_node("Director")
	_director.rng.seed = 7
	add_child_autofree(room)
	_director.start_floor(2)
	_director.map.open_room(_director.plan.exit)
	_director.boss.wake()
	_director.radio.call_hero(HeroBook.load_heroes()[2])
	_director.radio._arrive()
	return _director.radio.hero as HeroMeteor


func _finish_orbit(orbit: MeteorOrbit) -> void:
	while orbit._frame < MeteorOrbit.FRAMES:
		orbit._physics_process(STEP)


func _spot(body: MeteorBody, bone: String) -> Vector3:
	return body.skeleton.get_bone_global_pose(body.skeleton.find_bone(bone)).origin


## Quanto o punho direito passa da cabeça, no sentido do corpo.
func _fist_over_head(body: MeteorBody) -> float:
	return _spot(body, "R_Hand").y - _spot(body, "Head").y


## Quanto a mão direita passou para o lado esquerdo da outra. Negativo: não cruzou.
func _crossed(body: MeteorBody) -> float:
	return _spot(body, "R_Hand").x - _spot(body, "L_Hand").x


## Altura da cabeça de um corpo no mundo, do chão para cima.
func _head(skeleton: Skeleton3D) -> float:
	var at: Transform3D = skeleton.get_bone_global_pose(skeleton.find_bone("Head"))
	return (skeleton.global_transform * at).origin.y


func test_o_movimento_dele_dura_o_mesmo_que_a_cena() -> void:
	var body: MeteorBody = MeteorBody.new()
	add_child_autofree(body)
	var length: float = body._player.get_animation(&"orbit").length
	assert_almost_eq(length * 60.0, float(MeteorOrbit.FRAMES), 1.0)


func test_o_jogo_espera_a_cena_da_orbita() -> void:
	var orbit: MeteorOrbit = MeteorOrbit.play(self, "3F")
	watch_signals(orbit)
	assert_true(get_tree().paused)
	while orbit._frame < MeteorOrbit.FRAMES - 1:
		orbit._physics_process(STEP)
	assert_signal_not_emitted(orbit, "finished")
	assert_string_contains(orbit._caption.text, "3F", "quem chamou aparece")
	orbit._physics_process(STEP)
	assert_signal_emit_count(orbit, "finished", 1)
	assert_false(get_tree().paused)
	for i: int in MeteorOrbit.VEIL_FRAMES:
		orbit._physics_process(STEP)
	assert_true(orbit.is_queued_for_deletion())
	assert_signal_emit_count(orbit, "finished", 1)
	assert_false(get_tree().paused, "o clarão não para o jogo de novo")


func test_sair_no_meio_da_cena_solta_o_jogo() -> void:
	var orbit: MeteorOrbit = MeteorOrbit.play(self, "1F")
	orbit._physics_process(STEP)
	assert_true(get_tree().paused)
	orbit.free()
	assert_false(get_tree().paused)


func test_ele_dorme_ate_o_chamado() -> void:
	var orbit: MeteorOrbit = MeteorOrbit.play(self, "1F")
	assert_gt(MeteorOrbit.WAKE, MeteorOrbit.CALLS[-1], "primeiro apita, depois acorda")
	var least: float = _crossed(orbit._hero)
	while orbit._frame < MeteorOrbit.WAKE - 1:
		orbit._physics_process(STEP)
		least = minf(least, _crossed(orbit._hero))
	assert_eq(orbit._hero._skin.get_shader_parameter("open"), 0.0)
	assert_gt(least, 0.02, "braços cruzados o tempo todo")
	while orbit._frame < MeteorOrbit.PLUNGE:
		orbit._physics_process(STEP)
	assert_eq(orbit._hero._skin.get_shader_parameter("open"), 1.0)
	assert_gt(_fist_over_head(orbit._hero), 0.05, "mergulha de punho na frente")
	assert_true(orbit._hero._sheath.visible, "desce em chamas")
	orbit.free()


## A pálpebra é pintada no rosto: se perder a cabeça de vista, sobra branco no olho fechado.
func test_a_palpebra_acompanha_a_cabeca() -> void:
	var body: MeteorBody = MeteorBody.new()
	add_child_autofree(body)
	for frame: float in [0.0, 60.0, 133.0, 170.0, 300.0]:
		body.act(&"orbit", frame)
		var face: Projection = body._skin.get_shader_parameter("face")
		var now: Vector3 = body.skeleton.to_local(body.eyes())
		var back: Vector4 = face * Vector4(now.x, now.y, now.z, 1.0)
		var off: Vector3 = (
			Vector3(back.x, back.y, back.z) - Vector3(0.0, MeteorBody.LASH.y, MeteorBody.LASH.z)
		)
		assert_lt(off.length(), 0.001, "quadro %d" % frame)


func test_so_cai_depois_da_orbita() -> void:
	var meteor: HeroMeteor = _summon()
	for i: int in 200:
		meteor._physics_process(STEP)
	assert_eq(meteor._frame, 0)
	assert_false(meteor._comet.visible)
	_finish_orbit(meteor._orbit)
	assert_true(meteor._comet.visible)
	for i: int in meteor.data.fall_frames - 1:
		meteor._physics_process(STEP)
	var life: Damageable = meteor.villain.get_node("Damageable")
	assert_true(life.is_alive())
	assert_gt(meteor._comet.scale.x, FloorMap.CELL * 0.5, "a bola de fogo cobre a sala")
	meteor._physics_process(STEP)
	assert_false(life.is_alive())
	assert_true(_director.squad.standing().is_empty())


## Nada salva a equipe: nem a esquiva, nem estar finalizando alguém, nem a couraça do gás, nem o
## Memorial, que levantaria o primeiro caído.
func test_o_impacto_mata_todo_mundo_e_a_missao_acaba() -> void:
	var meteor: HeroMeteor = _summon()
	_finish_orbit(meteor._orbit)
	var team: Array[AgentCube] = _director.squad.members
	Casualties.vigil = true
	team[1].damageable.invulnerable = true
	team[2].damageable.shielded = true
	team[3].damageable.damage_multiplier = 0.0
	meteor._impact()
	assert_eq(_director.stage, BunkerDirector.Stage.LEAVING)
	assert_false(_director.won, "o vilão morto não vale vitória")
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		assert_false(life.is_alive(), "%s vivo" % life.body().name)
		assert_false(life.is_fallen(), "%s ainda levantaria" % life.body().name)
	await wait_physics_frames(Casualties.DATA.rise_frames + 3)
	assert_true(_director.squad.standing().is_empty(), "ninguém volta")


func test_o_memorial_larga_quem_ja_segurava() -> void:
	var meteor: HeroMeteor = _summon()
	_finish_orbit(meteor._orbit)
	var first: AgentCube = _director.squad.members[1]
	Casualties.vigil = true
	first.damageable.finish()
	assert_eq(_director.squad.undertaker.held, first)
	meteor._impact()
	assert_eq(_director.stage, BunkerDirector.Stage.LEAVING)
	await wait_physics_frames(Casualties.DATA.rise_frames + 3)
	assert_true(first.is_down())


func test_a_fumaca_abre_com_todo_mundo_no_chao() -> void:
	var meteor: HeroMeteor = _summon()
	_finish_orbit(meteor._orbit)
	await wait_physics_frames(5)
	# Um já esperava o médico de joelhos.
	var hurt: AgentCube = _director.squad.members[1]
	var bodies: Dictionary[Skeleton3D, float] = {}
	for agent: AgentCube in _director.squad.members:
		var model: AgentModel = (agent.get_node("Model") as AgentLook).model()
		bodies[model._skeleton] = _head(model._skeleton)
	var foe: EnemyModel = _director.boss.get_node("Model") as EnemyModel
	bodies[foe._skeleton] = _head(foe._skeleton)
	hurt.damageable.finish()
	await wait_physics_frames(15)
	assert_eq((hurt.get_node("Model") as AgentLook).model().base_animation(), "downed")
	meteor._impact()
	await wait_physics_frames(MeteorSky.SPREAD + MeteorSky.HOLD)
	for body: Skeleton3D in bodies:
		assert_lt(_head(body), bodies[body] * 0.5, "%s deitado" % body.get_path())
	for node: Node in _director.fight.find_children("*", "Civilian", true, false):
		var civilian: Civilian = node as Civilian
		assert_false(civilian.is_waiting())
		assert_eq(civilian._anim.assigned_animation, "die")
	await wait_physics_frames(BunkerDirector.RUIN_FRAMES - MeteorSky.SPREAD - MeteorSky.HOLD - 5)
	assert_true(is_instance_valid(foe), "o corpo do vilão fica até o fim")
	assert_lt(absf(foe.global_position.y), 0.3, "e não afunda no chão")


## De longe os corpos somem: a câmera chega perto na fumaça e só depois mostra o mapa.
func test_a_camera_chega_perto_de_quem_morreu_e_depois_abre() -> void:
	var meteor: HeroMeteor = _summon()
	_finish_orbit(meteor._orbit)
	var camera: IsoCamera = meteor.get_viewport().get_camera_3d() as IsoCamera
	assert_not_null(camera)
	assert_eq(camera.pull_back, meteor.data.fall_view)
	meteor._impact()
	assert_true(camera.is_following(meteor))
	assert_lt(camera.pull_back, 1.01)
	var hold: int = meteor.data.ruin_hold
	await wait_physics_frames(hold - 3)
	assert_true(camera.is_following(meteor), "perto enquanto a fumaça sai")
	await wait_physics_frames(6)
	assert_eq(camera.pull_back, meteor.data.fall_view)
	assert_false(camera.is_following(meteor))
	assert_gt(BunkerDirector.RUIN_FRAMES - hold, 60, "dá tempo de ver o mapa")


## A queda no mapa já foi a cena de morte: depois dela, só a saída.
func test_a_queda_nao_passa_de_novo_na_cena_de_morte() -> void:
	var meteor: HeroMeteor = _summon()
	_finish_orbit(meteor._orbit)
	meteor._impact()
	assert_eq(_director._last_blow, AttackData.Death.METEOR)
	await wait_physics_frames(BunkerDirector.RUIN_FRAMES + 10)
	assert_eq(_director.find_children("*", "KillCam", true, false), [])
	assert_lt(_director._leave_left, BunkerDirector.LEAVE_FRAMES, "já está saindo")


func test_o_fogo_pega_em_toda_sala_aberta() -> void:
	var meteor: HeroMeteor = _summon()
	_director.map.open_room(_director.plan.start)
	meteor._impact()
	var ruins: Array[Node] = _director.get_parent().find_children("*", "Node3D", true, false).filter(
		func(node: Node) -> bool: return node is MeteorRuins
	)
	assert_eq(ruins.size(), 1)
	assert_eq((ruins[0] as MeteorRuins).rooms.size(), _director.map.open_cells().size())


## Correr para outra sala durante a queda não apaga as que ficaram longe.
func test_o_mapa_inteiro_fica_aceso_enquanto_ele_cai() -> void:
	var meteor: HeroMeteor = _summon()
	_finish_orbit(meteor._orbit)
	var map: FloorMap = _director.map
	var start: Vector2i = _director.plan.start
	assert_gt((_director.plan.exit - start).length_squared(), 2, "uma longe da outra")
	map.focus(start)
	for cell: Vector2i in map.open_cells():
		assert_true(map.room_node(cell).visible, "sala %s" % cell)
	meteor.celebrate()
	assert_true(map.room_node(start).visible)
	assert_false(map.room_node(_director.plan.exit).visible, "sem queda, só o que está perto")


func test_nem_pedra_nem_fogo_escondem_quem_morreu() -> void:
	var meteor: HeroMeteor = _summon()
	var team: Array[AgentCube] = _director.squad.members
	for i: int in team.size():
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / team.size())
		team[i].global_position = meteor.global_position + way * (3.0 + i)
	meteor._impact()
	var ruins: Node = _director.get_parent().find_children("*", "MeteorRuins", true, false)[0]
	var seen: int = 0
	for node: Node in ruins.get_children():
		if not (node is MeshInstance3D or node is MeteorFire):
			continue
		seen += 1
		for agent: AgentCube in team:
			var off: Vector3 = (node as Node3D).global_position - agent.global_position
			off.y = 0.0
			assert_gt(off.length(), MeteorRuins.BODY_ROOM, agent.tag)
	assert_gt(seen, 8, "ainda sobra entulho")


func test_a_fumaca_abre_com_ele_de_joelho_e_so_depois_ele_se_levanta() -> void:
	var meteor: HeroMeteor = _summon()
	meteor._impact()
	var bones: Skeleton3D = meteor._body.find_children("*", "Skeleton3D", true, false)[0]
	var fist: int = bones.find_bone("R_Hand")
	var head: int = bones.find_bone("Head")
	var tall: float = bones.get_bone_global_rest(head).origin.y
	assert_eq(meteor._anim.current_animation, "rise")
	meteor._anim.seek((MeteorSky.SPREAD + MeteorSky.HOLD + MeteorSky.CLEAR * 0.5) / 60.0, true)
	assert_lt(bones.get_bone_global_pose(fist).origin.y, tall * 0.15, "punho no chão")
	assert_lt(bones.get_bone_global_pose(head).origin.y, tall * 0.8, "de joelho")
	meteor._anim.seek(meteor._anim.current_animation_length - 0.02, true)
	assert_gt(bones.get_bone_global_pose(head).origin.y, tall * 0.9, "de pé")
	meteor._anim.advance(0.1)
	assert_eq(meteor._anim.current_animation, "cheer", "só então comemora")


func test_vilao_morto_antes_do_impacto_cancela_a_queda() -> void:
	var meteor: HeroMeteor = _summon()
	_finish_orbit(meteor._orbit)
	for i: int in 30:
		meteor._physics_process(STEP)
	meteor.celebrate()
	assert_false(meteor._comet.visible)
	assert_true(meteor._body.visible)
	for i: int in meteor.data.fall_frames:
		meteor._physics_process(STEP)
	assert_false(_director.squad.standing().is_empty(), "ninguém morre")


func test_o_clarao_cobre_a_tela_e_vai_embora() -> void:
	var sky: MeteorSky = MeteorSky.new()
	add_child_autofree(sky)
	sky.strike()
	for i: int in MeteorSky.SPREAD:
		sky._physics_process(STEP)
	assert_true(sky.is_covering())
	for i: int in MeteorSky.HOLD + MeteorSky.CLEAR + 1:
		sky._physics_process(STEP)
	assert_false(sky.is_covering())
	assert_true(sky.is_queued_for_deletion())


func test_a_camera_abre_para_mostrar_o_mapa() -> void:
	var target: Node3D = Node3D.new()
	var camera: IsoCamera = IsoCamera.new()
	add_child_autofree(target)
	add_child_autofree(camera)
	camera.follow(target)
	for i: int in 240:
		camera._physics_process(STEP)
	var near: float = camera.size
	camera.pull_back = 2.0
	for i: int in 240:
		camera._physics_process(STEP)
	assert_almost_eq(camera.size, near * 2.0, near * 0.1)
