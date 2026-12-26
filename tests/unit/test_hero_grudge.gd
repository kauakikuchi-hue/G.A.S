extends GutTest
## Quem derrubou o vilão, o papel da glória e o herói que não atende.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _director: BunkerDirector
var _fight: FinalFight
var _said: Array[String] = []


func before_each() -> void:
	Session.clear()
	seed(7)
	_said = []
	var room: Node = BUNKER.instantiate()
	(room.get_node("Player") as AgentCube).is_player = false
	_director = room.get_node("Director")
	_director.rng.seed = 7
	add_child_autofree(room)
	_director.start_floor(2)
	_director.map.open_room(_director.plan.exit)
	_director.boss.wake()
	_fight = _director.fight
	for agent: AgentCube in _director.squad.members:
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
	_director.announced.connect(func(text: String) -> void: _said.append(text))


func after_each() -> void:
	Session.clear()
	ShopScreen.is_open = false
	get_tree().paused = false
	PathGrid.current = null


func _summon(index: int) -> Hero:
	_director.radio.call_hero(HeroBook.load_heroes()[index])
	_director.radio._arrive()
	return _director.radio.hero


func _down(by: Node3D) -> void:
	var blow: AttackData = AttackData.new()
	blow.damage = 99999.0
	_fight.villain.life.take_hit(blow, Vector3.FORWARD, Vector3.ZERO, 1.0, by)
	_fight.villain.life.finish()


func _credit() -> HeroCredit:
	for node: Node in _director.get_children():
		if node is HeroCredit:
			return node as HeroCredit
	return null


func _screen() -> PaperScreen:
	return _credit().get_node_or_null("PaperScreen") as PaperScreen


## Carimba a folha e devolve quanto o dinheiro mudou. As moedas do vilão já entraram.
func _choose(index: int) -> int:
	await wait_physics_frames(CreditData.load_data().beat_frames + 3)
	var screen: PaperScreen = _screen()
	assert_not_null(screen)
	var before: int = _director.squad.player.wallet.money
	screen._age = PaperScreen.WARM_FRAMES + 1
	screen.press(index)
	await wait_physics_frames(PaperScreen.STAMP_FRAMES + 2)
	return _director.squad.player.wallet.money - before


func test_golpe_do_heroi_nao_abre_papel() -> void:
	_summon(1)
	_down(null)
	assert_true(_director.won)
	assert_null(_credit())
	assert_true("QUICKSTEP SALVOU O DIA" in _said)
	assert_eq(HeroGrudge.offended, "")


func test_assinar_paga_o_bonus_e_o_heroi_salvou_o_dia() -> void:
	_summon(0)
	_down(_director.squad.player)
	assert_true(_director.won)
	assert_false("SHARK SALVOU O DIA" in _said, "primeiro o papel")
	assert_eq(await _choose(HeroCredit.SIGN), 60)
	assert_true("SHARK SALVOU O DIA" in _said)
	assert_eq(HeroGrudge.offended, "")
	assert_eq(_director.stage, BunkerDirector.Stage.LEAVING)


func test_a_verdade_multa_ensina_e_ofende() -> void:
	_summon(0)
	var squad: Squad = _director.squad
	squad.player.wallet.money = 100
	var fallen: AgentCube = squad.members[2]
	var blow: AttackData = AttackData.new()
	blow.damage = 9999.0
	fallen.damageable.take_hit(blow, Vector3.ZERO, Vector3.ZERO)
	squad.clock_of(fallen).give_up()
	var before: int = squad.player.skills.learned.points
	var dead: int = fallen.skills.learned.points
	_down(squad.members[1])
	assert_eq(await _choose(HeroCredit.TRUTH), -40)
	assert_eq(squad.player.skills.learned.points, before + 1)
	assert_eq(fallen.skills.learned.points, dead, "morto não ganha")
	assert_true("A EQUIPE SALVOU O DIA" in _said)
	assert_eq(HeroGrudge.offended, "Shark")


func test_multa_leva_so_o_que_ha() -> void:
	_summon(0)
	var player: AgentCube = _director.squad.player
	for money: int in [0, 12]:
		player.wallet.money = money
		var credit: HeroCredit = autofree(HeroCredit.new())
		_fight.villain.life.last_attacker = player
		credit.setup(_director)
		assert_eq(credit.papers()[1].gain, "- $ %d" % money)
		credit.settle(HeroCredit.TRUTH)
		assert_eq(player.wallet.money, 0)


func test_equipe_ganha_do_meteoro_ainda_no_ar() -> void:
	var meteor: HeroMeteor = _summon(2) as HeroMeteor
	meteor._orbit.queue_free()
	meteor._begin_fall()
	await wait_physics_frames(3)
	_down(_director.squad.player)
	assert_not_null(_credit())
	assert_false(meteor._comet.visible, "ele só pousa")
	assert_eq(await _choose(HeroCredit.SIGN), 90)
	assert_true("METEORO SALVOU O DIA" in _said)


func test_gas_no_chao_tambem_e_golpe_da_equipe() -> void:
	_summon(1)
	var patch: GasPatch = GasPatch.new()
	var burn: AttackData = AttackData.new()
	burn.damage = 99999.0
	burn.reach = 4.0
	patch.setup(_director.squad.player, burn, 60, 10)
	_director.add_child(patch)
	patch.global_position = _fight.villain.global_position
	patch._physics_process(0.0)
	assert_true(HeroCredit.is_from_team(_fight.villain))


func test_ofendido_nao_atende_a_missao_seguinte_e_depois_esquece() -> void:
	var heroes: Array[HeroData] = HeroBook.load_heroes()
	HeroGrudge.offend(heroes[1])
	HeroGrudge.end_mission()
	assert_eq(HeroGrudge.offended, "Quickstep", "o fim da própria missão não perdoa")
	HeroGrudge.read(JSON.parse_string(JSON.stringify(HeroGrudge.pack())))
	var papers: Array[Paper] = _director.radio.papers()
	assert_eq(papers[0].refusal, "")
	assert_eq(papers[1].refusal, "ofendido")
	assert_eq(papers[2].refusal, "grau C")
	HeroGrudge.end_mission()
	assert_eq(_director.radio.papers()[1].refusal, "")


func test_sempre_sobra_um_que_atende() -> void:
	var heroes: Array[HeroData] = HeroBook.load_heroes()
	HeroGrudge.offend(heroes[2])
	assert_false(HeroBook.answers(heroes[2], "C", heroes))
	assert_true(HeroBook.answers(heroes[0], "C", heroes))
	assert_true(HeroBook.answers(heroes[2], "C", [heroes[2]]), "sozinho, atende ofendido")
	HeroGrudge.offend(heroes[0])
	for letter: String in ["F", "E", "D", "C", "B", "A"]:
		assert_true(
			heroes.any(func(h: HeroData) -> bool: return HeroBook.answers(h, letter, heroes))
		)


func test_o_que_o_arquivo_traz_de_estranho_nao_ofende() -> void:
	for raw: Variant in [null, 3.0, [], {}, {"offended": "Ninguém", "fresh": 2.0}]:
		HeroGrudge.read(raw)
		var heroes: Array[HeroData] = HeroBook.load_heroes()
		assert_true(HeroBook.answers(heroes[0], "F", heroes))
	HeroGrudge.clear()
	assert_eq(HeroGrudge.offended, "")


func test_cada_heroi_tem_as_suas_tres_ilustracoes() -> void:
	for id: String in ["shark", "quickstep", "meteor"]:
		var hero: HeroData = load("res://data/hero_%s.tres" % id)
		for paper: String in ["sign", "truth", "call"]:
			var path: String = (
				"res://ui/paper/cards/%s_%s.jpg" % [paper, hero.display_name.to_lower()]
			)
			assert_true(ResourceLoader.exists(path), path)
