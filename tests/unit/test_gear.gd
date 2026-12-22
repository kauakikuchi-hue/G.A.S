extends GutTest
## Equipamentos, formações novas e o reforço do 3.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _director: BunkerDirector


func before_each() -> void:
	Session.clear()
	seed(3)
	var room: Node = BUNKER.instantiate()
	(room.get_node("Player") as AgentCube).is_player = false
	_director = room.get_node("Director")
	_director.rng.seed = 3
	add_child_autofree(room)


func after_each() -> void:
	Session.clear()
	PathGrid.current = null


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _director.squad.members:
		if agent.number() == number:
			return agent
	return null


func test_gear_is_bought_once_and_stays_with_the_team() -> void:
	var agent: AgentCube = _director.squad.player
	var gear: GearData = GearData.load_all()[0]
	assert_false(Session.wear(agent, gear), "sem dinheiro")
	agent.wallet.money = gear.price
	assert_true(Session.wear(agent, gear))
	assert_eq(agent.wallet.money, 0)
	agent.new_recruit()
	Session.restore_member(agent)
	assert_eq(agent.skills.gear, gear.id, "o recruta herda")
	assert_true(Session.wear(_member(4), gear), "o segundo número não paga de novo")


func test_ghillie_hides_only_who_stands_still() -> void:
	var skills: AgentSkills = _member(4).skills
	skills.gear = GearData.GHILLIE
	_member(4).velocity = Vector3.ZERO
	for i: int in AgentSkills.STILL_FRAMES:
		skills._physics_process(0.016)
	assert_true(skills.is_hidden())
	_member(4).velocity = Vector3.RIGHT * 3.0
	skills._physics_process(0.016)
	assert_false(skills.is_hidden())


func test_night_vision_reaches_further_in_the_dark() -> void:
	_director.squad.player.skills.gear = GearData.NIGHT
	_director.set_power(false)
	var reach: Array[float] = []
	for lamp: OmniLight3D in _director._lamps:
		reach.append(lamp.omni_range)
	assert_eq(reach.max(), BunkerDirector.NIGHT_LAMP)
	assert_eq(reach.min(), BunkerDirector.LAMP)


func test_formations_open_with_the_grade() -> void:
	var squad: Squad = _director.squad
	var seen: Array[String] = []
	for i: int in 8:
		squad.next_formation()
		seen.append(squad.formation().display_name)
	assert_false(seen.has("Ataque"), "equipe F só tem as três primeiras")
	squad.player.become("1C")
	seen.clear()
	for i: int in 8:
		squad.next_formation()
		seen.append(squad.formation().display_name)
	assert_true(seen.has("Emboscada"))


func test_radio_sends_one_recruit_per_level() -> void:
	var squad: Squad = _director.squad
	var radio: AgentCube = _member(3)
	var fallen: AgentCube = _member(4)
	squad.clock_of(fallen).lost = true
	assert_false(SkillActions.reinforce(radio, squad), "precisa do caminho Base")
	radio.skills.learned.learn(SkillTree.load_tree().find(&"base"))
	assert_true(SkillActions.reinforce(radio, squad))
	assert_false(squad.is_lost(fallen))
	assert_eq(squad.casualties(), 1, "a baixa continua contando para o grau")
	squad.clock_of(fallen).lost = true
	assert_false(SkillActions.reinforce(radio, squad), "uma vez por missão no nível 1")


func test_new_mishaps_start_and_end_clean() -> void:
	for kind: GDScript in [MishapGasLeak, MishapCollapse]:
		var mishap: Mishap = kind.new()
		mishap.setup(_director, _director.plan.rooms[_director.plan.start])
		_director.add_child(mishap)
		mishap.begin()
		if mishap is MishapGasLeak:
			mishap._physics_process(0.016)
		mishap.finish()
		assert_false(mishap.is_running())
		assert_eq(_director.squad.hazard_radius, 0.0)
		assert_true(_director.plan.can_finish())
		mishap.queue_free()
