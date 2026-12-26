extends GutTest
## O CORPO REAGIU: a oferta de reação depois de cada capanga.

var _settings: GasSettings = load("res://data/gas.tres")


func _hit(damage: float, shot: bool = false) -> AttackData:
	var hit: AttackData = AttackData.new()
	hit.damage = damage
	hit.hitstop_frames = 0
	hit.knockback = 0.0
	hit.is_shot = shot
	return hit


func test_a_oferta_traz_as_proprias_e_completa_com_gerais() -> void:
	var state: GasState = GasState.new(_settings)
	state.power = load("res://data/power_mist.tres")
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var seen: Dictionary[StringName, bool] = {}
	for i: int in 30:
		var found: Array[GasReaction] = ReactionOffer.options(state, rng)
		assert_eq(found.size(), 3)
		assert_eq([found[0].id, found[1].id], [&"decoy", &"stab"])
		assert_null(found[2].power)
		seen[found[2].id] = true
	assert_eq(seen.size(), 3, "a geral é sorteada")
	state.add_reaction(GasReaction.by_id(&"decoy"))
	for one: GasReaction in ReactionOffer.options(state, rng):
		assert_ne(one.id, &"decoy")
	for one: GasReaction in GasReaction.all():
		state.add_reaction(one)
	assert_eq(state.reactions.size(), 5)
	assert_eq(ReactionOffer.options(state, rng).size(), 0)


func test_cada_pessoa_escolhe_a_sua_na_vez() -> void:
	var director: BunkerDirector = await _open_bunker()
	var guest: Pilot = Party.join(3)
	director.squad.party.welcome(guest)
	var mine: GasState = director.squad.player.gas.state
	var his: GasState = director.squad.party.agent_of(guest).gas.state
	var offer: ReactionOffer = ReactionOffer.start(director)
	await wait_physics_frames(5)
	assert_false(ShopScreen.is_open, "primeiro um respiro")
	offer._wait = 1
	await wait_physics_frames(3)
	assert_eq(offer._screen.title, ReactionOffer.TITLE)
	assert_string_contains(offer._screen.note, mine.power.display_name)
	await _pick(offer, 1)
	assert_eq(mine.reactions.size(), 1)
	assert_eq(his.reactions.size(), 0)
	await wait_physics_frames(ReactionOffer.NEXT_FRAMES + 3)
	assert_eq(offer._screen.pilot, guest)
	await _pick(offer, 0)
	assert_eq(his.reactions.size(), 1)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(offer))


func test_a_oferta_espera_outra_tela_e_nao_abre_no_fim() -> void:
	var director: BunkerDirector = await _open_bunker()
	var offer: ReactionOffer = ReactionOffer.start(director)
	offer._wait = 1
	ShopScreen.is_open = true
	await wait_physics_frames(5)
	assert_null(offer._screen)
	ShopScreen.is_open = false
	director.stage = BunkerDirector.Stage.LEAVING
	await wait_physics_frames(3)
	assert_false(is_instance_valid(offer), "jogo perdido não oferece nada")
	director.stage = BunkerDirector.Stage.EXPLORE
	director.floor_index = 2
	offer = ReactionOffer.start(director)
	await wait_physics_frames(3)
	assert_false(is_instance_valid(offer), "nem no andar do vilão")


func test_caido_perde_a_vez_so_depois_de_esperar() -> void:
	var director: BunkerDirector = await _open_bunker()
	var offer: ReactionOffer = ReactionOffer.start(director)
	var agent: AgentCube = director.squad.player
	director.squad.control.set_physics_process(false)
	agent.damageable.take_hit(_hit(9999.0), Vector3.ZERO, Vector3.ZERO)
	offer._wait = 1
	await wait_physics_frames(5)
	assert_null(offer._screen)
	agent.get_up(1.0)
	await wait_physics_frames(3)
	assert_not_null(offer._screen, "levantou, escolhe")


func test_o_capanga_do_primeiro_andar_abre_a_oferta() -> void:
	var director: BunkerDirector = await _open_bunker()
	director.map.open_room(director.plan.exit)
	await wait_physics_frames(2)
	director.boss.life.finish()
	assert_not_null(director.get_node_or_null("ReactionOffer"))


func _open_bunker() -> BunkerDirector:
	Session.clear()
	var room: Node = (load("res://levels/bunker/bunker.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	await wait_physics_frames(3)
	return room.get_node("Director") as BunkerDirector


func _pick(offer: ReactionOffer, index: int) -> void:
	offer._screen._age = PaperScreen.WARM_FRAMES + 1
	offer._screen.press(index)
	await wait_physics_frames(PaperScreen.STAMP_FRAMES + 3)


func after_each() -> void:
	Party.clear()
	Session.clear()
	ShopScreen.is_open = false
	get_tree().paused = false
	for action: StringName in [&"mark", &"gas", &"order_gas"]:
		Input.action_release(action)
