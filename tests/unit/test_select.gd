extends GutTest
## "QUEM VAI?": um número por pessoa, em qualquer ordem de aperto, e a escolha vale na base e na
## missão.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const PAD: int = 6
const SCREENS: Array[Vector2i] = [Vector2i(1152, 648), Vector2i(1440, 648), Vector2i(1152, 864)]

var _agent: AgentCube
var _screen: SelectScreen
var _ended: Array[bool] = []


func before_each() -> void:
	Session.clear()
	Party.clear()
	Party.main_pad = Pilot.NO_DEVICE
	_ended = []
	_agent = AGENT.instantiate() as AgentCube
	_agent.tag = "1F"
	add_child_autofree(_agent)


func after_each() -> void:
	Online.live = null
	Pilot.main().feed(null)
	Party.clear()
	Party.main_pad = Pilot.NO_DEVICE
	Session.clear()
	get_tree().paused = false


func _open(on: Node = self) -> SelectScreen:
	_screen = SelectScreen.open(on, _agent)
	autofree(_screen)
	_screen.closed.connect(func(chosen: bool) -> void: _ended.append(chosen))
	_screen._age = SelectScreen.WARM_FRAMES + 1
	return _screen


func _pad(button: JoyButton, device: int = PAD) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = true
	_screen._input(event)


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = true
	_screen._input(event)


func _end() -> void:
	await wait_physics_frames(SelectScreen.CALM_FRAMES + SelectScreen.LEAVE_FRAMES + 4)


func _seated(numbers: Array[int]) -> SelectTable:
	var table: SelectTable = SelectTable.new()
	for slot: int in numbers.size():
		table.sit(slot, numbers[slot])
	return table


# --- A regra


func test_no_empate_o_lugar_menor_leva_e_o_outro_volta_a_escolher() -> void:
	var table: SelectTable = _seated([1, 3, 5])
	var both: Dictionary[int, int] = {2: SelectCode.confirm(4), 1: SelectCode.confirm(4)}
	assert_eq(table.obey(both), [2] as Array[int], "o 2 foi recusado")
	assert_true(table.is_ready(1))
	assert_false(table.is_ready(2))
	assert_true(table.is_taken(2), "está parado no número do outro")
	table.obey({2: SelectCode.point(5)} as Dictionary[int, int])
	assert_eq(table.obey({2: SelectCode.confirm(5)} as Dictionary[int, int]), [] as Array[int])
	assert_true(table.is_ready(2))


func test_dois_podem_olhar_o_mesmo_mas_so_um_leva() -> void:
	var table: SelectTable = _seated([1, 2])
	table.obey({1: SelectCode.point(1)} as Dictionary[int, int])
	assert_false(table.is_taken(1), "ninguém confirmou ainda")
	table.obey({0: SelectCode.confirm(1)} as Dictionary[int, int])
	assert_true(table.is_taken(1))
	assert_eq(table.obey({1: SelectCode.confirm(1)} as Dictionary[int, int]), [1] as Array[int])
	table.obey({0: SelectCode.UNDO} as Dictionary[int, int])
	assert_false(table.is_taken(1), "desistiu, soltou")


func test_confirmado_nao_anda_ate_desfazer() -> void:
	var table: SelectTable = _seated([1])
	table.obey({0: SelectCode.confirm(3)} as Dictionary[int, int])
	table.obey({0: SelectCode.point(5)} as Dictionary[int, int])
	assert_eq(table.at[0], 3)
	table.obey({0: SelectCode.UNDO} as Dictionary[int, int])
	table.obey({0: SelectCode.point(5)} as Dictionary[int, int])
	assert_eq(table.at[0], 5)


func test_quem_sai_solta_o_numero() -> void:
	var table: SelectTable = _seated([1, 2])
	table.obey({1: SelectCode.confirm(4)} as Dictionary[int, int])
	table.rise(1)
	assert_eq(table.owner_of(4), -1)
	assert_false(table.is_settled())
	table.obey({0: SelectCode.confirm(4)} as Dictionary[int, int])
	assert_true(table.is_settled())


func test_a_ordem_cabe_nos_cinco_comandos_da_loja() -> void:
	var seen: Array[int] = [0, SelectCode.UNDO, SelectCode.EXIT]
	for number: int in range(1, Squad.SIZE + 1):
		for code: int in [SelectCode.point(number), SelectCode.confirm(number)]:
			assert_eq(SelectCode.number_of(code), number)
			assert_does_not_have(seen, code)
			assert_lte(code, ShopCode.EXIT)
			seen.append(code)
	assert_eq(SelectCode.number_of(SelectCode.UNDO), 0)
	assert_eq(SelectCode.number_of(SelectCode.EXIT), 0)


# --- A tela


func test_sozinho_escolhe_carimba_e_a_tela_sai_sozinha() -> void:
	_open()
	assert_true(get_tree().paused, "o jogo espera")
	_key(KEY_3)
	_key(KEY_ENTER)
	await wait_physics_frames(3)
	assert_true(_screen.slots()[0].is_showing_ready())
	assert_eq(_ended.size(), 0, "primeiro o carimbo aparece")
	await _end()
	assert_eq(_ended, [true] as Array[bool])
	assert_eq(_agent.tag, "3F")
	assert_eq(Party.wishes[0], 3)
	assert_false(get_tree().paused)
	assert_false(ShopScreen.is_open)


func test_esc_desfaz_e_depois_volta_sem_mudar_nada() -> void:
	_open()
	_key(KEY_4)
	_key(KEY_ENTER)
	await wait_physics_frames(3)
	_key(KEY_ESCAPE)
	await wait_physics_frames(3)
	assert_false(_screen.table.is_ready(0), "o primeiro solta o número")
	assert_eq(_screen._leaving, 0)
	_key(KEY_ESCAPE)
	await _end()
	assert_eq(_ended, [false] as Array[bool])
	assert_eq(_agent.tag, "1F")


func test_cada_controle_entra_e_responde_so_pela_vaga_dele() -> void:
	_open()
	_pad(JOY_BUTTON_START, PAD)
	_pad(JOY_BUTTON_A, PAD + 1)
	await wait_physics_frames(2)
	assert_eq(Party.guests.size(), 2, "START ou A")
	assert_eq(_screen.table.at, {0: 1, 1: 2, 2: 3} as Dictionary[int, int])
	_pad(JOY_BUTTON_DPAD_DOWN, PAD)
	_pad(JOY_BUTTON_A, PAD + 1)
	await wait_physics_frames(2)
	assert_eq(_screen.number_at(1), 3, "olha o número do outro")
	assert_eq(_screen.number_at(0), 1, "o dono da tela não se mexeu")
	assert_true(_screen.slots()[1].is_showing_taken(), "carimbo OCUPADO")
	_pad(JOY_BUTTON_A, PAD)
	await wait_physics_frames(2)
	assert_false(_screen.table.is_ready(1), "o número já tem dono")
	_pad(JOY_BUTTON_DPAD_DOWN, PAD)
	await wait_physics_frames(1)
	_pad(JOY_BUTTON_A, PAD)
	await wait_physics_frames(SelectScreen.CALM_FRAMES + 4)
	assert_eq(_screen._leaving, 0, "falta o dono da tela")
	_key(KEY_ENTER)
	await _end()
	assert_eq(Party.wishes, {0: 1, 1: 4, 2: 3} as Dictionary[int, int])


func test_start_de_novo_devolve_a_vaga() -> void:
	_open()
	_pad(JOY_BUTTON_START)
	await wait_physics_frames(2)
	_pad(JOY_BUTTON_START)
	await wait_physics_frames(2)
	assert_eq(Party.guests.size(), 0)
	assert_eq(_screen.table.at.size(), 1)
	assert_ne(_screen.slots()[1].kind, SelectSlot.Kind.PERSON)


func test_o_controle_do_dono_nao_vira_convidado() -> void:
	Party.main_pad = PAD
	_open()
	_pad(JOY_BUTTON_A)
	await wait_physics_frames(2)
	assert_eq(Party.guests.size(), 0)
	assert_true(_screen.table.is_ready(0))
	_pad(JOY_BUTTON_B)
	await wait_physics_frames(2)
	assert_false(_screen.table.is_ready(0))


func test_as_cinco_vagas_mostram_os_cinco_numeros() -> void:
	_open()
	for turn: int in 7:
		var seen: Array[int] = []
		for slot: SelectSlot in _screen.slots():
			seen.append(slot.number())
		seen.sort()
		assert_eq(seen, [1, 2, 3, 4, 5] as Array[int])
		_screen.step(0, 1)
		await wait_physics_frames(1)


func test_o_retrato_responde_ao_dedo() -> void:
	_open()
	var slot: SelectSlot = _screen.slots()[0]
	var face: Rect2 = slot.portrait()
	var middle: Vector2 = face.get_center()
	_touch(slot, Vector2(middle.x, face.end.y - 10.0), Vector2.ZERO)
	await wait_physics_frames(1)
	assert_eq(_screen.number_at(0), 2, "a seta de baixo")
	_touch(slot, middle, Vector2(0.0, 80.0))
	await wait_physics_frames(1)
	assert_eq(_screen.number_at(0), 1, "arrastar para baixo traz o de cima")
	_touch(slot, middle, Vector2.ZERO)
	await wait_physics_frames(2)
	assert_true(_screen.table.is_ready(0), "tocar no meio confirma")
	_touch(slot, middle, Vector2.ZERO)
	await wait_physics_frames(2)
	assert_false(_screen.table.is_ready(0), "e tocar no carimbo desfaz")
	_touch(_screen.slots()[2], middle, Vector2.ZERO)
	await wait_physics_frames(2)
	assert_eq(_screen.table.ready_count(), 0, "a vaga dos outros não é minha")


func _touch(slot: SelectSlot, at: Vector2, drag: Vector2) -> void:
	for down: bool in [true, false]:
		var event: InputEventMouseButton = InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = at if down else at + drag
		slot._gui_input(event)


func test_nada_se_encosta_em_nenhuma_tela() -> void:
	for shape: Vector2i in SCREENS:
		var view: SubViewport = SubViewport.new()
		view.size = shape
		var frame: SubViewportContainer = SubViewportContainer.new()
		frame.add_child(view)
		add_child_autofree(frame)
		var screen: SelectScreen = _open(view)
		var whole: Rect2 = Rect2(Vector2.ZERO, shape)
		await wait_physics_frames(40)
		var pieces: Array[Rect2] = []
		for slot: SelectSlot in screen.slots():
			pieces.append(slot.get_rect())
		for piece: Control in [screen._heading, screen._exit, screen._count, screen._team]:
			pieces.append(piece.get_rect())
		for i: int in pieces.size():
			assert_true(whole.encloses(pieces[i]), "%s peça %d dentro" % [shape, i])
			for other: int in range(i + 1, pieces.size()):
				assert_false(pieces[i].intersects(pieces[other]), "%s: %d e %d" % [shape, i, other])
		var arrow: float = SelectSlot.ARROW_REACH * SelectSlot.UNIT
		assert_gt(arrow, 64.0, "a seta cabe num dedo")
		screen.free()
		get_tree().paused = false


func test_a_ficha_sai_da_run() -> void:
	_agent.become("4E")
	_agent.skills.learned = SkillSet.from_data({"points": 2, "levels": {"front": 1}}, 4)
	_agent.gas.state.max_fraction = 0.85
	for i: int in 3:
		Casualties.graves.append({"number": 4})
	Session.store(_agent)
	var file: RecruitFile = RecruitFile.of(4, Session.export_run())
	assert_eq([file.role, file.points, file.dead], ["FUZILEIRO", 2, 3])
	assert_eq(file.levels, [0, 0, 1] as Array[int])
	assert_eq(file.life, 102, "120 menos os 15% do gás")
	var fresh: RecruitFile = RecruitFile.of(2, Session.export_run())
	assert_eq([fresh.life, fresh.points, fresh.dead], [100, 1, 0], "recruta")


# --- Pela rede


func _net(slot: int) -> Online:
	var net: Online = autofree(Online.new())
	net._playing = true
	net.slot = slot
	Online.live = net
	return net


func _send(pilot: Pilot, code: int) -> void:
	var frame: PilotFrame = PilotFrame.new()
	for action: StringName in ShopCode.actions(code):
		frame.bits |= 1 << Pilot.ACTIONS.find(action)
	pilot.feed(frame)


func test_no_online_a_ordem_viaja_antes_de_valer() -> void:
	var net: Online = _net(1)
	Pilot.main().feed(PilotFrame.new())
	Party.join_remote(1)
	_open()
	_screen.step(1, 1)
	await wait_physics_frames(2)
	assert_eq(_screen.number_at(1), 3, "a minha vaga já mostra")
	assert_eq(_screen.table.at[1], 2, "mas a regra espera a rede")
	var sent: Array[StringName] = ShopCode.actions(SelectCode.point(3))
	for action: StringName in ShopScreen.PICKS:
		assert_eq(net._taps & 1 << Pilot.ACTIONS.find(action) != 0, action in sent, action)
	_screen.step(0, 1)
	_screen.confirm(0)
	assert_eq(_screen.table.at[0], 1, "não mexo na vaga dos outros")


func test_no_online_o_empate_acaba_igual_em_todas_as_maquinas() -> void:
	for slot: int in [0, 1, 2]:
		Party.clear()
		_net(slot)
		var pilots: Array[Pilot] = [Pilot.main(), Party.join_remote(1), Party.join_remote(2)]
		Pilot.main().feed(PilotFrame.new())
		_open()
		_send(pilots[2], SelectCode.confirm(5))
		_send(pilots[1], SelectCode.confirm(5))
		await wait_physics_frames(1)
		for pilot: Pilot in pilots:
			pilot.feed(PilotFrame.new())
		await wait_physics_frames(2)
		assert_eq(_screen.table.owner_of(5), 1, "na máquina %d" % slot)
		assert_false(_screen.table.is_ready(2))
		_screen.free()
		get_tree().paused = false


func test_as_escolhas_viajam_com_a_partida() -> void:
	Party.join_remote(1)
	Party.join_remote(3)
	Party.read_wishes({0: 1, 1: 4, 2: 3, 3: 9})
	assert_eq(Party.wishes, {1: 4} as Dictionary[int, int], "só de quem está aqui e que existe")
	Party.read_wishes("lixo")
	assert_eq(Party.wishes.size(), 0)
