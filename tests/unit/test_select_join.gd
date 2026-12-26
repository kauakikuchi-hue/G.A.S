extends GutTest
## O número escolhido em "QUEM VAI?" vale na base, na missão, no armário e na abertura.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const PAD: int = 6

var _agent: AgentCube


func before_each() -> void:
	Session.clear()
	Party.clear()
	Party.main_pad = Pilot.NO_DEVICE
	_agent = AGENT.instantiate() as AgentCube
	_agent.tag = "1F"
	add_child_autofree(_agent)


func after_each() -> void:
	Party.clear()
	Session.clear()
	get_tree().paused = false


func _key(screen: SelectScreen, code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	screen._input(event)


func _end() -> void:
	await wait_physics_frames(SelectScreen.CALM_FRAMES + SelectScreen.LEAVE_FRAMES + 4)


func _lobby() -> Lobby:
	var lobby: Lobby = LOBBY.instantiate() as Lobby
	add_child_autofree(lobby)
	return lobby


func test_na_base_o_convidado_e_o_numero_que_escolheu() -> void:
	var guest: Pilot = Party.join(PAD)
	Party.wishes[1] = 4
	var lobby: Lobby = _lobby()
	var party: LobbyParty = lobby.get_node("Party") as LobbyParty
	assert_eq(party.body_of(guest).tag, "4F")
	Party.wishes[1] = 5
	await wait_physics_frames(2)
	assert_eq(party.body_of(guest).tag, "5F", "escolheu outro no armário")
	(lobby.get_node("Player") as AgentCube).become("5F")
	await wait_physics_frames(2)
	assert_ne(party.body_of(guest).number(), 5, "dois nunca com o mesmo")


func test_sem_escolher_fica_com_o_que_ninguem_pediu() -> void:
	var first: Pilot = Party.join(PAD)
	Party.join(PAD + 1)
	Party.wishes[2] = 2
	assert_eq(Party.number_for(first, [1] as Array[int]), 3, "o 2 é do outro convidado")
	Party.leave(Party.by_device(PAD + 1))
	assert_eq(Party.wishes.size(), 0, "quem sai libera o número")
	assert_eq(Party.number_for(first, [1] as Array[int]), 2)


func test_na_missao_cada_um_assume_o_seu() -> void:
	var first: Pilot = Party.join(PAD)
	var second: Pilot = Party.join(PAD + 1)
	Party.wishes[2] = 2
	var squad: Squad = _squad()
	assert_eq(squad.party.agent_of(second).number(), 2, "quem escolheu passa na frente")
	assert_eq(squad.party.agent_of(first).number(), 3)


func _squad() -> Squad:
	var squad: Squad = Squad.new()
	squad.data = load("res://data/squad.tres")
	squad.brain = load("res://data/brain.tres")
	add_child_autofree(squad)
	squad.assemble(_agent)
	return squad


func test_quem_entra_no_meio_escolhe_no_canto_sem_parar_ninguem() -> void:
	var squad: Squad = _squad()
	var guest: Pilot = Party.join(PAD)
	squad.party.drop(guest)
	guest = Party.join(PAD)
	var corner: SelectCorner = SelectCorner.call_in(
		squad.party, guest, _agent, squad.party._is_open
	)
	await wait_physics_frames(4)
	assert_false(get_tree().paused)
	assert_null(squad.party.agent_of(guest), "até lá a IA joga com todos")
	corner.step(-1)
	assert_eq(corner.number, 1)
	corner.confirm()
	await wait_physics_frames(2)
	assert_null(squad.party.agent_of(guest), "o 1 é do dono da tela")
	for i: int in 3:
		corner.step(1)
	corner.confirm()
	await wait_physics_frames(SelectCorner.STAMP_FRAMES + 3)
	assert_eq(squad.party.agent_of(guest).number(), 4)
	assert_false(is_instance_valid(corner))


func test_a_aba_agentes_do_armario_abre_a_selecao() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player") as AgentCube
	var shop: ShopScreen = HubScreens.locker(lobby, player)
	shop._age = ShopScreen.WARM_FRAMES + 1
	assert_eq(shop._parts[shop._part].title, "EQUIPAMENTO", "o resto continua como era")
	shop.turn_part(-1)
	await wait_physics_frames(ShopScreen.LEAVE_FRAMES + 4)
	assert_null(lobby.get_node_or_null("ShopScreen"))
	var screen: SelectScreen = lobby.get_node_or_null("SelectScreen") as SelectScreen
	assert_not_null(screen)
	assert_true(get_tree().paused, "o jogo continua esperando")
	screen._age = SelectScreen.WARM_FRAMES + 1
	screen.step(0, 1)
	await wait_physics_frames(1)
	screen.confirm(0)
	await _end()
	assert_eq(player.tag, "2F")
	assert_false(get_tree().paused)


func test_jogar_passa_pela_selecao() -> void:
	var menu: GameMenu = GameMenu.new()
	add_child_autofree(menu)
	var title: GameTitle = GameTitle.new().setup(_agent, menu)
	add_child_autofree(title)
	title.choose()
	var screen: SelectScreen = get_node_or_null("SelectScreen") as SelectScreen
	assert_not_null(screen)
	assert_false(title._box.visible)
	screen._age = SelectScreen.WARM_FRAMES + 1
	_key(screen, KEY_ESCAPE)
	await _end()
	assert_true(title._box.visible, "voltar cai na abertura")
	assert_eq(_agent.process_mode, Node.PROCESS_MODE_DISABLED)
	title.choose()
	screen = get_node_or_null("SelectScreen") as SelectScreen
	screen._age = SelectScreen.WARM_FRAMES + 1
	_key(screen, KEY_ENTER)
	await _end()
	assert_eq(_agent.process_mode, Node.PROCESS_MODE_INHERIT, "agora sim, a base")
