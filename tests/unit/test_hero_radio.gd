extends GutTest
## Chamar o herói é escolha do jogador: a chamada, a espera, as hordas e quem vem à toa.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _director: BunkerDirector
var _radio: HeroRadio
var _squad: Squad
var _said: Array[String] = []


func before_each() -> void:
	Session.clear()
	_said = []
	var room: Node = BUNKER.instantiate()
	_director = room.get_node("Director")
	_director.rng.seed = 7
	add_child_autofree(room)
	_radio = _director.radio
	_squad = _director.squad
	for agent: AgentCube in _squad.members:
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
		agent.damageable.damage_multiplier = 0.0
	_director.announced.connect(func(text: String) -> void: _said.append(text))
	await wait_physics_frames(2)


func after_each() -> void:
	Session.clear()
	SlowTime.stop()
	get_tree().paused = false
	PathGrid.current = null


func _agent(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


## A tela passa a comandar o 3, com o comando na mão do teste.
func _be_three() -> AgentCube:
	_squad.control.take_number(3)
	return _agent(3)


func _call(index: int = 0) -> void:
	_radio.call_hero(HeroBook.load_heroes()[index])


## Reclamar ou comemorar de costas para a câmera esconde o gesto.
func test_o_heroi_se_apresenta_de_frente_para_a_tela() -> void:
	_call()
	_radio._arrive()
	var hero: Hero = _radio.hero
	for i: int in 8:
		var way: Vector3 = Shop.SCREEN_DOWN.rotated(Vector3.UP, TAU * i / 8.0)
		_squad.player.global_position = hero.global_position + way * 3.0
		for show: Callable in [hero.celebrate, hero.sulk]:
			show.call()
			for frame: int in 40:
				hero._perform(1.0 / 60.0)
			var front: Vector3 = -hero._body.global_basis.z
			assert_gt(front.dot(Shop.SCREEN_DOWN), 0.6, "%d graus" % (i * 45))


## Caindo dentro do vilão ou atrás dele, o corpo do outro esconde a chegada inteira.
func test_com_o_vilao_colado_na_equipe_o_heroi_pousa_a_vista() -> void:
	_director.map.open_room(_director.plan.exit)
	var boss: EnemyBoss = _director.boss
	boss.wake()
	boss.global_position = FloorMap.center_of(_director.plan.exit)
	for i: int in 8:
		var way: Vector3 = Shop.SCREEN_DOWN.rotated(Vector3.UP, TAU * i / 8.0)
		var here: Vector3 = boss.global_position + way * 1.6
		_squad.player.global_position = here
		var spot: Vector3 = _director.hero_spot()
		var off: Vector3 = spot - boss.global_position
		var at: String = "%d graus" % (i * 45)
		assert_gt(off.length(), boss.stats.body_size.x * 0.5 + 1.0, "fora do vilão, " + at)
		assert_gt(off.dot(Shop.SCREEN_DOWN), 1.0, "à frente dele na tela, " + at)
		assert_gt(spot.distance_to(here), 1.0, "sem cair no jogador, " + at)


func test_segurar_a_tecla_abre_a_tela_e_o_toque_nao() -> void:
	var three: AgentCube = _be_three()
	watch_signals(three.get_node("Ability"))
	var ability: AgentAbility = three.get_node("Ability")
	var press: PilotFrame = PilotFrame.new()
	press.bits = three.pilot._bit(&"ability")
	three.pilot.feed(PilotFrame.new())
	for hold: int in [3, RadioData.load_data().hold_frames + 1]:
		for i: int in hold:
			three.pilot.feed(press)
			ability._physics_process(0.0)
		three.pilot.feed(PilotFrame.new())
		ability._physics_process(0.0)
		assert_signal_emit_count(ability, "radio_asked", 0 if hold == 3 else 1)
	three.pilot.feed(null)
	assert_not_null(_radio._choosing, "a tela dos heróis")
	assert_eq(_radio.papers()[0].gain, "70 s")
	assert_eq(_radio.papers()[1].gain, "45 s")
	assert_eq(_radio.papers()[2].gain, "110 s")


func test_quem_joga_de_tres_para_no_radio_e_larga_quando_quer() -> void:
	var three: AgentCube = _be_three()
	var mine: Pilot = three.pilot
	_call()
	_radio.take(three)
	assert_true(_radio.is_playing(three))
	assert_ne(three.pilot, mine, "o corpo para, o comando vai para o jogo")
	assert_true(mine.busy)
	assert_not_null(_radio.game)
	_radio.drop()
	assert_eq(three.pilot, mine)
	assert_false(mine.busy)
	assert_eq(_radio.state, HeroRadio.State.WAITING, "largar não cancela a chamada")


func test_acerto_tira_tres_segundos_e_erro_soma_um() -> void:
	_call()
	var before: int = _radio.left
	_radio.score(true)
	assert_eq(_radio.left, before - 180)
	_radio.score(false)
	assert_eq(_radio.left, before - 120)
	_radio.left = _radio.total
	_radio.score(false)
	assert_eq(_radio.left, _radio.total, "nunca passa do tempo do herói")


func test_golpe_no_meio_perde_a_rodada_sem_mexer_no_tempo() -> void:
	var three: AgentCube = _be_three()
	_call()
	_radio.take(three)
	var before: int = _radio.left
	three.damageable.damaged.emit(AttackData.new(), Vector3.ZERO, Vector3.ZERO)
	assert_null(_radio.game)
	assert_eq(_radio.result, 0)
	assert_eq(_radio.left, before)


func test_o_tres_de_ia_adianta_sozinho_e_devagar() -> void:
	_squad.control.take_number(1)
	_call()
	var before: int = _radio.left
	for i: int in RadioData.load_data().ally_every + 1:
		_radio._physics_process(0.0)
	assert_eq(_radio.left, before - RadioData.load_data().ally_every - 1 - 180)
	assert_true(_agent(3).on_radio, "com as mãos no rádio, não atira")


func test_as_hordas_crescem_e_tem_teto() -> void:
	_call()
	var rules: RadioData = RadioData.load_data()
	var counts: Array[int] = []
	for wave: int in 6:
		_radio._wave_left = 1
		_radio._send_horde()
		counts.append(_radio._horde.size())
	assert_eq(counts[0], rules.horde_first)
	assert_gt(counts[1] - counts[0], counts[0] - 1, "cada uma é maior")
	assert_eq(counts[-1], rules.horde_limit)
	assert_true("ELES OUVIRAM O RÁDIO" in _said)


func test_uma_chamada_por_missao() -> void:
	_call(0)
	_call(1)
	assert_eq(_radio.data.display_name, "Shark")


func test_chamado_a_toa_ele_se_ofende_e_vai_embora() -> void:
	_call(1)
	assert_false(_director.has_big_threat())
	_radio._arrive()
	var hero: Hero = _radio.hero
	watch_signals(hero)
	var frames: int = Hero.DROP_FRAMES + RadioData.load_data().scorn_frames + Hero.EXIT_FRAMES
	for i: int in frames + 5:
		if is_instance_valid(hero) and not hero.is_queued_for_deletion():
			hero._physics_process(1.0 / 60.0)
	assert_signal_emitted(hero, "scorned")
	assert_signal_emitted(hero, "left_us")
	assert_eq(HeroGrudge.offended, "Quickstep")
	assert_true("QUICKSTEP: PERDA DE TEMPO" in _said)
	assert_eq(_radio.state, HeroRadio.State.SPENT)


func test_meteoro_a_toa_nao_derruba_o_predio() -> void:
	_call(2)
	_radio._arrive()
	var hero: HeroMeteor = _radio.hero as HeroMeteor
	assert_false(get_tree().paused, "sem a cena da órbita")
	for i: int in 200:
		hero._physics_process(1.0 / 60.0)
	assert_eq(_squad.standing().size(), Squad.SIZE)
	assert_eq(HeroGrudge.offended, "Meteoro")


func test_sem_o_tres_o_sinal_se_perde() -> void:
	_call()
	var three: AgentCube = _agent(3)
	three.damageable.damage_multiplier = 1.0
	var blow: AttackData = AttackData.new()
	blow.damage = 9999.0
	three.damageable.take_hit(blow, Vector3.ZERO, Vector3.ZERO)
	var before: int = _radio.left
	_radio._physics_process(0.0)
	assert_eq(_radio.left, before, "com o 3 no chão a contagem para")
	_squad.clock_of(three).give_up()
	_radio._physics_process(0.0)
	assert_eq(_radio.state, HeroRadio.State.SPENT)
	assert_true("SINAL PERDIDO" in _said)


func test_a_tela_mostra_o_jogo_a_quem_joga_e_a_tarja_aos_outros() -> void:
	var hud: CombatHud = _director.get_parent().get_node("CombatHud")
	var panel: RadioPanel = hud.get_node("Radio")
	var keys: KeyTag = hud.get_node("Keys")
	panel._process(0.0)
	assert_false(panel.visible)
	_squad.control.take_number(1)
	assert_eq(keys.tap_text(), "FORMAÇÃO")
	assert_eq(keys.hold_text(), "")
	var three: AgentCube = _be_three()
	assert_eq(keys.hold_text(), "RÁDIO")
	_call()
	panel._process(0.0)
	assert_true(panel.visible)
	assert_false(panel.is_open())
	_radio.take(three)
	assert_true(panel.is_open())
	_radio.score(true)
	assert_eq(panel.change_text(), "- 3 s")
	_radio.score(false)
	assert_eq(panel.change_text(), "+ 1 s")


func test_a_chamada_atravessa_o_elevador_e_o_heroi_nao() -> void:
	_call(0)
	_director.start_floor(1)
	assert_eq(_radio.state, HeroRadio.State.WAITING, "ainda está a caminho")
	_radio._arrive()
	assert_eq(_radio.state, HeroRadio.State.HERE)
	_director.start_floor(2)
	assert_eq(_radio.state, HeroRadio.State.SPENT)
	assert_null(_radio.hero)


func test_no_capanga_ele_luta_comemora_e_sai_sem_se_ofender() -> void:
	_director.map.open_room(_director.plan.exit)
	_director.boss.wake()
	assert_true(_director.has_big_threat())
	_call(0)
	_radio._arrive()
	var hero: Hero = _radio.hero
	watch_signals(hero)
	for i: int in Hero.DROP_FRAMES + 2:
		hero._physics_process(1.0 / 60.0)
	assert_eq(hero.villain, _director.boss)
	_director.boss.life.take_hit(_huge(), Vector3.FORWARD, Vector3.ZERO)
	_director.boss.life.finish()
	assert_false(_director.has_big_threat())
	for i: int in 900:
		if is_instance_valid(hero) and not hero.is_queued_for_deletion():
			hero._physics_process(1.0 / 60.0)
	assert_signal_emitted(hero, "left_us")
	assert_signal_not_emitted(hero, "scorned")
	assert_eq(HeroGrudge.offended, "")


func _huge() -> AttackData:
	var blow: AttackData = AttackData.new()
	blow.damage = 99999.0
	return blow
