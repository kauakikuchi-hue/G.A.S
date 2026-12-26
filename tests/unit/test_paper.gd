extends GutTest
## A escolha em folhas de papel, que serve ao gás, às baixas, aos contratos e ao herói.

const SQUAD_ROOM: PackedScene = preload("res://levels/test_room.tscn")

var _got: Array[int] = []


func before_each() -> void:
	_got = []


func after_each() -> void:
	Party.clear()
	get_tree().paused = false


func _open(count: int, chooser: Pilot = null) -> PaperScreen:
	var papers: Array[Paper] = []
	for i: int in count:
		papers.append(Paper.make("FOLHA %d" % i, "Muda uma coisa.", "$ 10", &"medkit"))
	var screen: PaperScreen = PaperScreen.open(self, "ESCOLHA", papers, "", chooser)
	autofree(screen)
	screen.picked.connect(func(index: int) -> void: _got.append(index))
	screen._age = PaperScreen.WARM_FRAMES + 1
	return screen


func test_carimba_uma_vez_solta_o_jogo_e_avisa() -> void:
	var screen: PaperScreen = _open(3)
	assert_true(get_tree().paused, "o jogo espera")
	assert_true(ShopScreen.is_open, "no online, as teclas não chegam ao agente")
	screen.press(1)
	screen.press(2)
	assert_eq(_got.size(), 0, "primeiro o carimbo aparece")
	await wait_physics_frames(PaperScreen.STAMP_FRAMES + 3)
	assert_eq(_got, [1] as Array[int], "a segunda escolha não vale")
	assert_false(get_tree().paused)
	assert_false(ShopScreen.is_open)


func test_folha_recusada_nao_leva_carimbo() -> void:
	var screen: PaperScreen = _open(2)
	screen.papers[0].refusal = "sem verba"
	screen.press(0)
	await wait_physics_frames(PaperScreen.STAMP_FRAMES + 3)
	assert_eq(_got.size(), 0)
	assert_true(get_tree().paused, "continua aberta")


func test_so_fecha_sem_escolher_quando_pode() -> void:
	var screen: PaperScreen = _open(3)
	screen.press(PaperScreen.NONE)
	assert_eq(screen._leaving, 0)
	screen.closable()
	screen.press(PaperScreen.NONE)
	await wait_physics_frames(PaperScreen.LEAVE_FRAMES + 3)
	assert_eq(_got, [PaperScreen.NONE] as Array[int])


func test_convidado_que_sai_nao_trava_a_mesa() -> void:
	var guest: Pilot = Party.join(3)
	var screen: PaperScreen = _open(3, guest)
	await wait_physics_frames(2)
	assert_eq(screen._leaving, 0, "com ele aqui, espera")
	Party.leave(guest)
	await wait_physics_frames(PaperScreen.STAMP_FRAMES + 4)
	assert_eq(_got, [0] as Array[int])


func test_o_controle_do_convidado_nao_mexe_na_folha_do_dono() -> void:
	Party.join(3)
	var screen: PaperScreen = _open(3)
	var press: InputEventJoypadButton = InputEventJoypadButton.new()
	press.device = 3
	press.button_index = JOY_BUTTON_A
	press.pressed = true
	assert_false(screen._is_his(press))
	press.device = 0
	assert_true(screen._is_his(press))


func test_quatro_folhas_cabem_nas_tres_proporcoes() -> void:
	var screen: PaperScreen = _open(4)
	for card: PaperCard in screen.cards():
		assert_true(
			Rect2(Vector2.ZERO, screen._panel.size).encloses(Rect2(card.position, card.size))
		)
	var cards: Array[PaperCard] = screen.cards()
	for i: int in cards.size() - 1:
		assert_gt(cards[i + 1].position.x, cards[i].position.x + PaperCard.SIZE.x)


func test_a_nevoa_vale_com_a_equipe_junto() -> void:
	var room: Node = SQUAD_ROOM.instantiate()
	add_child_autofree(room)
	var squad: Squad = room.find_children("*", "Squad", true, false)[0] as Squad
	await wait_physics_frames(3)
	var agent: AgentCube = squad.player
	agent.gas.state.power = load("res://data/power_mist.tres")
	agent.gas.request()
	await wait_physics_frames(agent.gas.settings.inhale_frames + 20)
	assert_true(agent.gas.is_active())
	var life: Damageable = agent.damageable
	assert_almost_eq(life.aggro * life.veil, 0.05, 0.001, "quem joga some da vista")
	agent.gas.cancel()
	await wait_physics_frames(2)
	assert_eq(life.veil, 1.0)
