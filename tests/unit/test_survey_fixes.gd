extends GutTest
## O que o levantamento de 22/12/2026 corrigiu: kill cam, frasco do 5, tempo no chão e carreira.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const SQUAD: SquadData = preload("res://data/squad.tres")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")

var _tree: SkillTree = SkillTree.load_tree()
var _squad: Squad
var _medic: AgentCube


func before_each() -> void:
	Session.clear()
	KillCam._last = -1


func after_each() -> void:
	Session.clear()


func _field() -> void:
	_medic = AGENT.instantiate()
	_medic.is_player = false
	_medic.tag = "5F"
	add_child_autofree(_medic)
	_squad = Squad.new()
	_squad.data = SQUAD
	_squad.brain = load("res://data/brain.tres")
	add_child_autofree(_squad)
	_squad.assemble(_medic)
	for agent: AgentCube in _squad.members:
		agent.process_mode = Node.PROCESS_MODE_DISABLED


func _enemy(at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = GRUNT.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	return enemy


func _teach(id: StringName, levels: int) -> void:
	_medic.skills.learned.points = levels
	for i: int in levels:
		assert_true(_medic.skills.learned.learn(_tree.find(id)))


func _patches() -> Array[Node]:
	return get_children().filter(func(n: Node) -> bool: return n is GasPatch)


func test_kill_cam_sabe_quem_matou() -> void:
	_field()
	var enemy: EnemyCube = _enemy(Vector3(0, 0, -1))
	_medic.damageable.take_hit(enemy.attack, Vector3.ZERO, Vector3.ZERO, 1.0, enemy)
	assert_eq(_medic.damageable.last_attacker, enemy)
	_medic.damageable.take_hit(MishapGasLeak.POISON, Vector3.ZERO, Vector3.ZERO)
	assert_null(_medic.damageable.last_attacker, "veneno não é culpa do mutante de antes")


func test_todo_mutante_cabe_em_toda_morte() -> void:
	for file: String in DirAccess.get_files_at("res://data"):
		if not file.begins_with("enemy_") or not file.ends_with("_stats.tres"):
			continue
		var stats: EnemyStats = load("res://data/" + file)
		for style: int in KillCam.CLIPS:
			var cam: KillCam = KillCam.new()
			cam.style = style as AttackData.Death
			cam.culprit = stats
			add_child(cam)
			var ended: Array[bool] = []
			cam.finished.connect(ended.append.bind(true))
			for i: int in KillCam.FRAMES:
				cam._physics_process(1.0 / 60.0)
			assert_eq(ended.size(), 1, "%s, morte %d" % [file, style])
		await get_tree().process_frame


func test_morte_nao_repete_em_seguida() -> void:
	for style: AttackData.Death in KillCam.OTHER_WAY:
		KillCam._last = -1
		var first: AttackData.Death = KillCam.pick(style, true)
		assert_eq(first, style)
		assert_ne(KillCam.pick(style, true), first)


func test_choque_pisca_no_maximo_tres_vezes_por_segundo() -> void:
	assert_lte(60.0 / KillCam.FLASH_FRAMES, 3.0)


func test_frasco_so_com_a_quimica() -> void:
	_field()
	_enemy(Vector3(0, 0, -6.5))
	(_medic.get_node("Aim") as AgentAim).forced_direction = Vector3.FORWARD
	await wait_physics_frames(2)
	var ability: AgentAbility = _medic.get_node("Ability")
	assert_false(ability._throw_flask())
	_teach(&"chem", 1)
	assert_true(ability.flask_is_safe())
	assert_true(ability._throw_flask())


func test_ia_nao_joga_o_frasco_num_colega() -> void:
	_field()
	_teach(&"chem", 1)
	_enemy(Vector3(0, 0, -6.5))
	(_medic.get_node("Aim") as AgentAim).forced_direction = Vector3.FORWARD
	await wait_physics_frames(2)
	var ability: AgentAbility = _medic.get_node("Ability")
	assert_true(ability.flask_is_safe(), "longe de todos")
	_squad.members[1].global_position = Vector3(0.8, 0, -6.5)
	assert_false(ability.flask_is_safe())


func test_frasco_deixa_mancha_que_fere() -> void:
	_field()
	var enemy: EnemyCube = _enemy(Vector3(0, 0, -5))
	var life: Damageable = enemy.get_node("Damageable")
	var before: float = life.health
	GasFlask.toss(_medic, Vector3(0, 0, -5), 6.0)
	await wait_physics_frames(Grenade.FUSE + 5)
	assert_eq(_patches().size(), 1)
	assert_almost_eq(life.health, before - 6.0, 0.01)
	await wait_physics_frames(GasFlask.PATCH_FRAMES + 5)
	assert_eq(_patches().size(), 0)


func test_frasco_sem_dono_so_some() -> void:
	var loner: AgentCube = AGENT.instantiate()
	add_child(loner)
	GasFlask.toss(loner, Vector3(0, 0, -6.5), 6.0)
	loner.free()
	await wait_physics_frames(Grenade.FUSE + 5)
	assert_eq(_patches().size(), 0)


func test_reanimacao_da_mais_tempo() -> void:
	var counts: Array[int] = []
	for patience: float in [1.0, 1.5]:
		var clock: DownClock = DownClock.new(SQUAD)
		for i: int in 8:
			clock.fall()
		var frames: int = 1
		while clock.tick(false, 1.0, patience) == DownClock.Event.NONE:
			frames += 1
		counts.append(frames)
	assert_eq(counts[0], SQUAD.min_window_frames)
	assert_almost_eq(float(counts[1]), counts[0] * 1.5, 2.0)


func test_carreira_conta_missoes_e_enterrados() -> void:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.tag = "1F"
	add_child_autofree(agent)
	Session.store(agent)
	Session.finish_mission(agent, false, 5)
	Session.finish_mission(agent, true, 1)
	assert_eq(Session.career(), "2 missões, 6 agentes enterrados")
	var saved: Dictionary = Session.export_run()
	Session.clear()
	assert_eq(Session.career(), "0 missões, 0 agentes enterrados")
	Session.import_run(saved)
	assert_eq(Session.career(), "2 missões, 6 agentes enterrados")
