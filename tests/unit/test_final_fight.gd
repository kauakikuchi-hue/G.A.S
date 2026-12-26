extends GutTest
## Luta final: dá para vencer sem herói, e o que cada um faz quando vem.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _director: BunkerDirector
var _fight: FinalFight


func before_each() -> void:
	seed(7)
	var room: Node = BUNKER.instantiate()
	(room.get_node("Player") as AgentCube).is_player = false
	_director = room.get_node("Director")
	_director.rng.seed = 7
	add_child_autofree(room)
	_director.start_floor(2)
	_director.map.open_room(_director.plan.exit)
	_director.boss.wake()
	_fight = _director.fight


func after_each() -> void:
	get_tree().paused = false
	PathGrid.current = null


func _life() -> Damageable:
	return _fight.villain.get_node("Damageable") as Damageable


func _hero(index: int) -> Hero:
	_director.radio.call_hero(HeroBook.load_heroes()[index])
	_director.radio._arrive()
	return _director.radio.hero


func test_sem_heroi_o_vilao_tambem_cai() -> void:
	var said: Array[String] = []
	_director.announced.connect(func(text: String) -> void: said.append(text))
	var blow: AttackData = AttackData.new()
	blow.damage = 99999.0
	_life().take_hit(blow, Vector3.FORWARD, Vector3.ZERO, 1.0, _director.squad.player)
	_life().finish()
	assert_true(_director.won)
	assert_null(_director.radio.hero)
	assert_true("A EQUIPE SALVOU O DIA" in said)


func test_villain_at_zero_falls_and_only_the_finish_wins() -> void:
	_hero(1)
	var blow: AttackData = AttackData.new()
	blow.damage = 99999.0
	var stage: BunkerDirector.Stage = _director.stage
	_life().take_hit(blow, Vector3.FORWARD, Vector3.ZERO)
	assert_true(_life().is_fallen())
	assert_eq(_director.stage, stage)
	assert_false(_director.won)
	_life().finish()
	assert_ne(_director.stage, stage, "finalizado, a missão acaba")


func test_only_one_hero_comes() -> void:
	var first: Hero = _hero(0)
	_director.radio.call_hero(HeroBook.load_heroes()[1])
	assert_eq(_director.radio.hero, first)
	assert_eq(_director.radio.state, HeroRadio.State.HERE)


func test_meteor_waits_for_a_high_grade() -> void:
	var meteor: HeroData = HeroBook.load_heroes()[2]
	assert_false(HeroBook.is_unlocked(meteor, "F"))
	assert_false(HeroBook.is_unlocked(meteor, "D"))
	assert_true(HeroBook.is_unlocked(meteor, "C"))
	assert_true(HeroBook.is_unlocked(meteor, "A"))
	assert_true(HeroBook.is_unlocked(HeroBook.load_heroes()[0], "F"))


func test_shark_bites_after_five_leaps_and_pins_the_villain() -> void:
	var shark: HeroShark = _hero(0) as HeroShark
	shark.global_position = _fight.villain.global_position
	shark._land()
	shark.leaps = 5
	shark.villain = _fight.villain
	shark._mode = HeroShark.Mode.LEAP
	shark._frame = shark.data.leap_frames
	shark._to = shark.global_position
	shark._fly()
	assert_eq(shark.leaps, 0)
	assert_true(_fight.villain.is_kneeling())
	assert_eq(shark.data.bite_frames, 240, "4 segundos")
	assert_eq(shark.data.bite_wait, 900, "15 segundos sem repetir")


## Ele ficava em pé no ar, por cima do vilão, sem encostar a boca em nada.
func test_shark_never_lets_go_of_the_nape_and_vaults_over() -> void:
	var shark: HeroShark = _hero(0) as HeroShark
	shark._land()
	shark._land_left = 0
	shark.villain = _fight.villain
	shark._start_bite()
	var way: Vector3 = Basis(Vector3.UP, shark._bite_yaw) * Vector3.FORWARD
	var body: EnemyModel = _fight.villain.get_node("Model") as EnemyModel
	var widest: float = 0.0
	var before: Vector3 = Vector3.ZERO
	while shark._mode == HeroShark.Mode.BITE:
		await wait_physics_frames(1)
		if shark._mode != HeroShark.Mode.BITE or shark._frame <= HeroShark.POUNCE:
			continue
		shark._hang_on()
		assert_almost_eq(shark._mouth().distance_to(body.nape()), HeroShark.BITE_SHORT, 0.02)
		var foot: Vector3 = shark._skeleton.to_global(
			shark._skeleton.get_bone_global_pose(shark._skeleton.find_bone("L_Foot")).origin
		)
		before = foot if before == Vector3.ZERO else before
		widest = maxf(widest, foot.distance_to(before))
	assert_gt(widest, 0.8, "o corpo chicoteia")
	assert_eq(shark._mode, HeroShark.Mode.LEAP, "solta com um salto, não some")
	assert_gt((shark._to - _fight.villain.global_position).dot(way), 0.0, "passa por cima dele")


func test_quickstep_pulls_the_agent_out_and_recharges() -> void:
	var quick: HeroQuickstep = _hero(1) as HeroQuickstep
	var agent: AgentCube = _director.squad.player
	agent.global_position = _fight.center() + Vector3(1.0, 0.0, 0.0)
	_fight.villain.global_position = _fight.center()
	_fight.villain._target = agent.damageable
	_fight.villain._start_attack(Vector3.RIGHT)
	quick._pull_out(agent, _fight.villain)
	assert_gt(agent.global_position.distance_to(_fight.center()), 3.0)
	assert_eq(quick._save_wait, 600, "10 segundos")
	assert_true(get_tree().paused, "o mundo para no salvamento")


func test_meteor_kills_everyone() -> void:
	var meteor: HeroMeteor = _hero(2) as HeroMeteor
	meteor._impact()
	assert_false(_life().is_alive())
	assert_true(_director.squad.standing().is_empty())
	assert_false(_director.won, "a run acaba")


func test_rescued_civilian_pays() -> void:
	watch_signals(_fight.nearest_civilian(_fight.center()))
	var civilian: Civilian = _fight.nearest_civilian(_fight.center())
	civilian.rescue()
	assert_eq(_fight.saved, 1)
	assert_ne(_fight.nearest_civilian(_fight.center()), civilian)
