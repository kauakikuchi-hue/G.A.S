extends GutTest
## Luta final: couraça, chamada do herói e o que cada um faz.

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
	_fight = _director.fight


func after_each() -> void:
	get_tree().paused = false
	PathGrid.current = null


func _life() -> Damageable:
	return _fight.villain.get_node("Damageable") as Damageable


func _hero(index: int) -> Hero:
	_fight.summon(HeroCall.load_heroes()[index])
	return _fight.hero


func test_villain_cannot_fall_before_the_hero_comes() -> void:
	var blow: AttackData = AttackData.new()
	blow.damage = 400.0
	for i: int in 60:
		_life().take_hit(blow, Vector3.FORWARD, Vector3.ZERO)
	assert_true(_life().is_alive())
	_hero(1)
	assert_eq(_life().damage_multiplier, 1.0, "o herói quebra a couraça")


func test_only_one_hero_comes() -> void:
	var first: Hero = _hero(0)
	assert_eq(_hero(1), first)


func test_meteor_waits_for_a_high_grade() -> void:
	var meteor: HeroData = HeroCall.load_heroes()[2]
	assert_false(HeroCall.is_unlocked(meteor, "F"))
	assert_false(HeroCall.is_unlocked(meteor, "D"))
	assert_true(HeroCall.is_unlocked(meteor, "C"))
	assert_true(HeroCall.is_unlocked(meteor, "A"))
	assert_true(HeroCall.is_unlocked(HeroCall.load_heroes()[0], "F"))


func test_shark_bites_after_five_leaps_and_pins_the_villain() -> void:
	var shark: HeroShark = _hero(0) as HeroShark
	shark.global_position = _fight.villain.global_position
	shark.leaps = 4
	shark._strike_from_above()
	assert_eq(shark.leaps, 0)
	assert_true(_fight.villain.is_kneeling())
	assert_eq(shark.data.bite_frames, 240, "4 segundos")
	assert_eq(shark.data.bite_wait, 900, "15 segundos sem repetir")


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
