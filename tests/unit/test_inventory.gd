extends GutTest
## O inventário mostra o que o agente tem de verdade e não mexe em nada da partida.

const ROOM: PackedScene = preload("res://levels/test_room.tscn")
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const TREMOR: Disease = preload("res://data/disease_tremor.tres")
const PAD: int = 6

var _room: Node
var _squad: Squad
var _own: OwnCard
var _screen: InventoryScreen


func before_each() -> void:
	Session.clear()
	Party.clear()
	Party.main_pad = Pilot.NO_DEVICE
	_room = ROOM.instantiate()
	add_child_autofree(_room)
	(_room.get_node("WaveDirector") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_squad = _room.get_node("Squad")
	_own = _room.get_node("CombatHud/Own")
	await wait_physics_frames(2)


func after_each() -> void:
	if is_instance_valid(_screen):
		_screen.free()
	_screen = null
	if is_instance_valid(Online.live):
		Online.live._playing = false
		Online.live.set_process(true)
		Online.live.set_physics_process(true)
	get_tree().paused = false
	Session.clear()
	Party.clear()
	Party.main_pad = Pilot.NO_DEVICE


func _open(who: Pilot = null) -> InventoryScreen:
	_screen = InventoryScreen.open(_room, _squad, who)
	return _screen


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	_screen._input(event)


func _pad(button: JoyButton, device: int) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.button_index = button
	event.device = device
	event.pressed = true
	_screen._input(event)


func _tap(point: Vector2) -> InputEventScreenTouch:
	var event: InputEventScreenTouch = InputEventScreenTouch.new()
	event.position = point
	event.pressed = true
	return event


func _click(point: Vector2) -> InputEventMouseButton:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = true
	return event


func _play_online() -> Online:
	var online: Online = Online.hub(get_tree())
	online.set_process(false)
	online.set_physics_process(false)
	online.slot = 0
	online._playing = true
	return online


func test_abre_para_o_jogo_e_fecha_devolvendo_tudo() -> void:
	var hud: CanvasLayer = _room.get_node("CombatHud")
	for code: Key in [KEY_I, KEY_ESCAPE]:
		assert_not_null(_open())
		assert_true(get_tree().paused)
		assert_false(hud.visible, "a HUD some atrás da bancada")
		_key(code)
		assert_false(_screen.visible, "some na hora")
		assert_true(get_tree().paused, "o jogo espera a tecla ser solta")
		await wait_physics_frames(InventoryScreen.LEAVE_FRAMES + 3)
		assert_false(is_instance_valid(_screen))
		assert_false(get_tree().paused)
		assert_false(InventoryScreen.is_open)
		assert_true(hud.visible)


func test_nao_abre_em_cima_de_outra_tela() -> void:
	ShopScreen.is_open = true
	assert_null(_open(), "loja ou ficha")
	ShopScreen.is_open = false
	GameMenu.is_open = true
	assert_null(_open(), "menu")
	GameMenu.is_open = false
	get_tree().paused = true
	assert_null(_open(), "jogo já parado por outra coisa")
	assert_true(get_tree().paused)
	get_tree().paused = false
	_squad.player.process_mode = Node.PROCESS_MODE_DISABLED
	assert_null(_open(), "tela de título")
	_squad.player.process_mode = Node.PROCESS_MODE_INHERIT
	assert_not_null(_open())
	assert_null(InventoryScreen.open(_room, _squad), "um só por vez")


func test_o_menu_ouve_a_tecla_e_nao_abre_por_cima_do_inventario() -> void:
	var menu: GameMenu = GameMenu.new()
	menu.in_mission = true
	menu.squad = _squad
	add_child_autofree(menu)
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_I
	key.pressed = true
	menu._input(key)
	assert_true(InventoryScreen.is_open)
	key.physical_keycode = KEY_ESCAPE
	menu._input(key)
	assert_false(GameMenu.is_open)
	_screen = menu.get_node("Inventory")


func test_no_online_o_jogo_segue_e_o_agente_fica_parado() -> void:
	var online: Online = _play_online()
	online._step = Lockstep.new()
	online._step.setup(true, [0] as Array[int], 0)
	online.tick = 0
	_open()
	assert_false(get_tree().paused, "no online ninguém para o jogo dos outros")
	Input.action_press(&"move_right")
	online._sample()
	Input.action_release(&"move_right")
	var sent: PackedByteArray = online._step._inputs[0][0]
	assert_eq(sent, PilotFrame.new().pack(), "nada do inventário viaja")


func test_entrar_no_online_com_ele_aberto_solta_o_jogo() -> void:
	_open()
	assert_true(get_tree().paused)
	_play_online()
	_screen._process(0.01)
	assert_false(get_tree().paused)


func test_uma_ficha_ou_a_loja_que_abre_toma_o_lugar() -> void:
	var hud: CanvasLayer = _room.get_node("CombatHud")
	_play_online()
	_open()
	var paper: PaperScreen = PaperScreen.new()
	_screen._on_node_added(paper)
	assert_false(InventoryScreen.is_open)
	assert_true(hud.visible, "a ficha é quem esconde a HUD agora")
	paper.free()


func test_o_que_aparece_e_o_que_o_agente_tem() -> void:
	var agent: AgentCube = _squad.player
	agent.shot.magazine.rounds = 3
	agent.wallet.money = 85
	agent.damageable.health = 41.5
	var table: KitTable = _open().table()
	assert_eq(table.agent, agent)
	assert_eq(table.item(&"weapon").title, agent.shot.magazine.data.display_name)
	assert_eq(table.item(&"life").gain, "42 de 100", "um fio de vida nunca some")
	assert_eq(table.item(&"power").title, AgentSheet.UNKNOWN)
	assert_null(table.item(&"disease"), "quem está são não tem doença na tela")
	assert_false(table.item(&"kit0").has)
	agent.gas.state.use()
	agent.gas.state.disease = TREMOR
	agent.skills.boosts = {&"health": 25.0} as Dictionary[StringName, float]
	table._process(0.0)
	assert_eq(table.item(&"power").title, agent.gas.state.power.display_name)
	assert_eq(table.item(&"disease").title, agent.gas.state.disease.display_name)
	assert_true(table.item(&"kit0").has, "a compra aparece com a tela aberta")


func test_todo_poder_doenca_e_corpo_tem_texto() -> void:
	var agent: AgentCube = _squad.player
	var state: GasState = agent.gas.state
	state.use()
	for file: String in DirAccess.get_files_at("res://data"):
		if not file.ends_with(".tres"):
			continue
		if file.begins_with("power_"):
			state.power = load("res://data/" + file)
			assert_ne(AgentSheet.power(agent).effect, "", file)
		elif file.begins_with("disease_"):
			state.disease = load("res://data/" + file)
			assert_ne(AgentSheet.disease(agent).effect, "", file)
		elif file.begins_with("body_") and load("res://data/" + file) is BodyType:
			state.body = load("res://data/" + file)
			assert_ne(AgentSheet.body(agent).effect, "", file)


func test_as_reacoes_do_corpo_aparecem_ate_cinco_e_cabem() -> void:
	var agent: AgentCube = _squad.player
	assert_eq(AgentSheet.reactions(agent).size(), 0, "sem reação, nada quebra")
	agent.gas.state.power = load("res://data/power_drag.tres")
	for id: StringName in [&"burp", &"contagion", &"craving", &"pile", &"human_shield"]:
		agent.gas.state.add_reaction(GasReaction.by_id(id))
	var table: KitTable = _open().table()
	assert_eq(AgentSheet.reactions(agent).size(), AgentSheet.MAX_REACTIONS)
	assert_eq(table.item(&"reaction4").effect, GasReaction.by_id(&"human_shield").effect)
	assert_null(table.item(&"reaction5"))
	var most: float = KitTable.RIGHT * KitTable.PART
	assert_lte(table.box(&"reaction4").end.x, most + 0.5, "a fila cheia não passa da margem")


func test_as_setas_chegam_a_tudo_e_nada_fica_em_cima_de_nada() -> void:
	for member: AgentCube in _squad.members:
		var table: KitTable = KitTable.new()
		table.squad = _squad
		table.members = _squad.members
		add_child_autofree(table)
		member.gas.state.disease = TREMOR
		table.show_agent(member)
		var seen: Array[StringName] = [table.chosen]
		var at: int = 0
		while at < seen.size():
			for turn: Vector2i in InventoryScreen.DPAD.values():
				var next: StringName = KitTable.next_spot(table._boxes, seen[at], turn)
				if not next in seen:
					seen.append(next)
			at += 1
		var page: Rect2 = Rect2(Vector2.ZERO, table.size)
		for spot: StringName in table.spots():
			assert_has(seen, spot, "%s sem caminho até %s" % [member.tag, spot])
			assert_true(page.encloses(table.box(spot)), spot)
			for other: StringName in table.spots():
				if other != spot:
					assert_false(table.box(spot).intersects(table.box(other)), spot + other)


func test_cabe_nas_tres_proporcoes() -> void:
	_open()
	var rubber: Vector2 = KitTable.PANEL.size * KitTable.PART
	for view: Vector2 in [Vector2(1152, 648), Vector2(1440, 648), Vector2(1152, 864)]:
		assert_lte(rubber.x, view.x)
		assert_lte(rubber.y, view.y)
	assert_eq(_screen.table().scale, Vector2.ONE, "no tamanho do desenho, sem encolher")


func test_tocar_escolhe_troca_de_agente_e_fecha() -> void:
	_open()
	var table: KitTable = _screen.table()
	_screen._input(_tap(table.position + table.box(&"gas").get_center()))
	assert_eq(table.chosen, &"gas")
	_screen._input(_tap(table.position + table.tab_box(3).get_center()))
	assert_eq(table.agent.number(), 4)
	assert_eq(table.chosen, &"gas", "o lugar escolhido continua ao trocar")
	assert_eq(_squad.player.number(), 1, "olhar não troca quem se comanda")
	_key(KEY_E)
	assert_eq(table.agent.number(), 5)
	_key(KEY_2)
	assert_eq(table.agent.number(), 2)
	_screen._input(_click(table.position + table.close_box().get_center()))
	assert_false(_screen.visible)


func test_o_cartao_abre_menos_em_cima_das_balas() -> void:
	var button: TouchButton = _own.get_node("ReloadTouch")
	button.visible = true
	_own._input(_tap(button.get_global_rect().get_center()))
	assert_false(InventoryScreen.is_open, "ali é recarregar")
	_own._input(_tap(_own.global_position + Vector2(12, 12)))
	assert_true(InventoryScreen.is_open)
	_screen = _room.get_node("CombatHud/Inventory")


func test_na_luta_o_clique_no_cartao_e_tiro() -> void:
	var point: Vector2 = _own.global_position + Vector2(12, 12)
	_squad.player.in_fight = true
	_own._input(_click(point))
	assert_false(InventoryScreen.is_open)
	_squad.player.in_fight = false
	_own._input(_click(point))
	assert_true(InventoryScreen.is_open)
	_screen = _room.get_node("CombatHud/Inventory")


func test_na_base_a_placa_abre_o_agente_de_quem_joga() -> void:
	_room.free()
	var place: Node = Node.new()
	add_child_autofree(place)
	var player: AgentCube = AGENT.instantiate()
	player.tag = "1F"
	place.add_child(player)
	var layer: CanvasLayer = BaseTag.layered()
	place.add_child(layer)
	var tag: BaseTag = layer.get_child(0)
	assert_eq(tag.agent(), player)
	tag._input(_tap(tag.global_position + Vector2(10, 10)))
	assert_true(InventoryScreen.is_open)
	_screen = place.get_node("Inventory")
	assert_eq(_screen.table().agent, player)
	assert_eq(_screen.table().members.size(), 1)
	assert_eq(_screen.table().place, "BASE")


func test_na_mesma_tela_abre_o_agente_de_quem_apertou() -> void:
	var guest: Pilot = Party.join(PAD)
	_squad.party.welcome(guest)
	var his: AgentCube = _squad.party.agent_of(guest)
	assert_ne(his, _squad.player)
	_open(guest)
	assert_eq(_screen.table().agent, his)
	var before: StringName = _screen.table().chosen
	_pad(JOY_BUTTON_DPAD_DOWN, PAD + 1)
	assert_eq(_screen.table().chosen, before, "o controle do outro não anda aqui")
	_pad(JOY_BUTTON_DPAD_DOWN, PAD)
	assert_ne(_screen.table().chosen, before)
	_pad(JOY_BUTTON_B, PAD)
	assert_false(_screen.visible)
