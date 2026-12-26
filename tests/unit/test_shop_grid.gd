extends GutTest
## A grade de compras na mão de quem joga: setas, WASD, controle, clique, toque e rede.

const PAD: int = 0
const FRAME: float = 0.02

var _screen: ShopScreen
## O que chegou à regra: a parte e o cartão.
var _taken: Array[Vector2i] = []


func before_each() -> void:
	_taken = []


func after_each() -> void:
	for event: InputEvent in _every_way():
		_send(event, false)
	Party.clear()
	Online.live = null
	KeyBinds.on_pad = false
	KeyBinds.on_touch = false
	get_tree().paused = false


func _part(which: int, count: int, columns: int = 3) -> ShopPart:
	var rows: Callable = func() -> Array[ShopRow]:
		var list: Array[ShopRow] = []
		for i: int in count:
			list.append(ShopRow.make("Carta %d" % i, "Faz algo", "$ 1", true, true))
		return list
	var take: Callable = func(index: int) -> bool:
		_taken.append(Vector2i(which, index))
		return true
	return ShopPart.make("PARTE %d" % which, rows, take).shaped(columns, 2)


## A tela aberta, já aceitando escolhas e andando só quando o teste manda.
func _open(counts: Array[int], columns: int = 3) -> void:
	var parts: Array[ShopPart] = []
	for i: int in counts.size():
		parts.append(_part(i, counts[i], columns))
	_screen = ShopScreen.new().setup(parts)
	add_child_autofree(_screen)
	_screen.set_process(false)
	_screen._age = ShopScreen.WARM_FRAMES + 1
	_screen._process(FRAME)


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	return event


func _button(which: JoyButton) -> InputEventJoypadButton:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = PAD
	event.button_index = which
	return event


func _stick(axis: JoyAxis, amount: float) -> InputEventJoypadMotion:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = PAD
	event.axis = axis
	event.axis_value = amount
	return event


## Direita, baixo, esquerda, cima em cada jeito de apertar.
func _ways() -> Dictionary[String, Array]:
	return {
		"setas": [_key(KEY_RIGHT), _key(KEY_DOWN), _key(KEY_LEFT), _key(KEY_UP)],
		"WASD": [_key(KEY_D), _key(KEY_S), _key(KEY_A), _key(KEY_W)],
		"direcional":
		[
			_button(JOY_BUTTON_DPAD_RIGHT),
			_button(JOY_BUTTON_DPAD_DOWN),
			_button(JOY_BUTTON_DPAD_LEFT),
			_button(JOY_BUTTON_DPAD_UP)
		],
		"analógico":
		[
			_stick(JOY_AXIS_LEFT_X, 1.0),
			_stick(JOY_AXIS_LEFT_Y, 1.0),
			_stick(JOY_AXIS_LEFT_X, -1.0),
			_stick(JOY_AXIS_LEFT_Y, -1.0)
		],
	}


func _every_way() -> Array[InputEvent]:
	var all: Array[InputEvent] = []
	for list: Array in _ways().values():
		all.append_array(list)
	return all


func _send(like: InputEvent, down: bool) -> void:
	var event: InputEvent = like.duplicate()
	if event is InputEventJoypadMotion:
		if not down:
			(event as InputEventJoypadMotion).axis_value = 0.0
	else:
		event.set("pressed", down)
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## Aperta e solta, com a tela lendo entre um e outro.
func _tap(event: InputEvent) -> void:
	_send(event, true)
	_screen._process(FRAME)
	_send(event, false)
	_screen._process(FRAME)


func _press(event: InputEvent) -> void:
	event.set("pressed", true)
	_screen._input(event)


func test_setas_wasd_e_controle_andam_nas_quatro_direcoes() -> void:
	for how: String in _ways():
		_open([6] as Array[int])
		var seen: Array[int] = []
		for event: InputEvent in _ways()[how]:
			_tap(event)
			seen.append(_screen._at)
		assert_eq(seen, [1, 4, 3, 0] as Array[int], how)
		_screen.free()
		get_tree().paused = false


func test_segurar_repete_e_para_na_ponta_da_fileira() -> void:
	_open([12] as Array[int], 4)
	_send(_key(KEY_D), true)
	_screen._process(FRAME)
	assert_eq(_screen._at, 1, "o primeiro passo sai na hora")
	_screen._process(StepInput.WAIT * 0.5)
	assert_eq(_screen._at, 1, "e o segundo espera")
	_screen._process(StepInput.WAIT * 0.6)
	assert_eq(_screen._at, 2)
	for i: int in 5:
		_screen._process(StepInput.EVERY + 0.01)
	assert_eq(_screen._at, 3, "não pula para a fileira de baixo")


func test_a_folga_do_analogico_nao_anda() -> void:
	_open([6] as Array[int])
	_tap(_stick(JOY_AXIS_LEFT_X, 0.4))
	assert_eq(_screen._at, 0)


func test_a_direcao_que_ja_vinha_apertada_nao_vale() -> void:
	_send(_key(KEY_D), true)
	_open([6] as Array[int])
	for i: int in 40:
		_screen._process(FRAME)
	assert_eq(_screen._at, 0, "o jogador chegou andando")
	_send(_key(KEY_D), false)
	_screen._process(FRAME)
	_tap(_key(KEY_D))
	assert_eq(_screen._at, 1)


func test_da_ultima_fileira_incompleta_se_chega_na_saida_e_se_volta() -> void:
	_open([5] as Array[int])
	_screen._select(2)
	_tap(_key(KEY_DOWN))
	assert_eq(_screen._at, 4, "embaixo não há terceiro: cai no último")
	_tap(_key(KEY_RIGHT))
	assert_eq(_screen._at, 4, "a casa vazia não se escolhe")
	_tap(_key(KEY_DOWN))
	assert_eq(_screen._zone, ShopScreen.Zone.EXIT)
	_tap(_key(KEY_UP))
	assert_eq(_screen._zone, ShopScreen.Zone.GRID)
	assert_eq(_screen._at, 4, "volta para onde estava")


func test_por_cima_da_grade_se_chega_nas_partes() -> void:
	_open([4, 2] as Array[int])
	_tap(_key(KEY_UP))
	assert_eq(_screen._zone, ShopScreen.Zone.PARTS)
	_tap(_key(KEY_RIGHT))
	assert_eq(_screen._part, 1)
	_tap(_key(KEY_RIGHT))
	assert_eq(_screen._part, 1, "não dá a volta")
	_tap(_key(KEY_DOWN))
	assert_eq(_screen._zone, ShopScreen.Zone.GRID)
	_press(_button(JOY_BUTTON_A))
	assert_eq(_taken, [Vector2i(1, 0)] as Array[Vector2i])


func test_uma_parte_so_nao_tem_para_onde_subir() -> void:
	_open([4] as Array[int])
	_tap(_key(KEY_UP))
	assert_eq(_screen._zone, ShopScreen.Zone.GRID)


func test_q_e_e_os_ombros_trocam_de_parte() -> void:
	_open([4, 4] as Array[int])
	for pair: Array in [
		[_key(KEY_E), _key(KEY_Q)],
		[_button(JOY_BUTTON_RIGHT_SHOULDER), _button(JOY_BUTTON_LEFT_SHOULDER)]
	]:
		_press(pair[0])
		assert_eq(_screen._part, 1)
		_press(pair[1])
		assert_eq(_screen._part, 0)


func test_confirmar_e_sair_no_teclado_e_no_controle() -> void:
	for pair: Array in [
		[_key(KEY_ENTER), _key(KEY_ESCAPE)], [_button(JOY_BUTTON_A), _button(JOY_BUTTON_B)]
	]:
		_taken = []
		_open([6] as Array[int])
		_tap(_key(KEY_D))
		_press(pair[0])
		assert_eq(_taken, [Vector2i(0, 1)] as Array[Vector2i])
		_press(pair[1])
		assert_gt(_screen._leaving, 0, "a tela está saindo")
		_press(pair[0])
		assert_eq(_taken.size(), 1, "de saída não compra mais")
		_screen.free()
		get_tree().paused = false


func test_o_primeiro_clique_escolhe_e_o_segundo_leva() -> void:
	_open([6] as Array[int])
	_screen._cards[4].pressed.emit()
	assert_eq(_screen._at, 4)
	assert_eq(_taken.size(), 0, "um clique só não gasta nada")
	_screen._cards[2].pressed.emit()
	assert_eq(_taken.size(), 0, "nem um em cada cartão")
	_screen._cards[2].pressed.emit()
	assert_eq(_taken, [Vector2i(0, 2)] as Array[Vector2i])


## De verdade: o dedo e o mouse na tela, com a janela do teste por baixo.
func test_o_dedo_e_o_mouse_acertam_o_cartao() -> void:
	_open([6] as Array[int])
	_screen.layer = 200
	await wait_process_frames(2)
	_screen._panel.offset_transform_enabled = false
	for touch: bool in [true, false]:
		var event: InputEvent = InputEventMouseButton.new()
		if touch:
			event = InputEventScreenTouch.new()
		else:
			event.set("button_index", MOUSE_BUTTON_LEFT)
		var card: ShopCard = _screen._cards[5 if touch else 3]
		event.set("position", card.get_global_rect().get_center())
		for down: bool in [true, false]:
			event.set("pressed", down)
			get_viewport().push_input(event, true)
		assert_eq(_screen._at, 5 if touch else 3, "toque" if touch else "clique")
	assert_eq(_taken.size(), 0)


func test_a_casa_vazia_nao_responde() -> void:
	_open([4] as Array[int])
	assert_eq(_screen._cards.size(), 6, "a grade mostra as seis casas")
	assert_true(_screen._cards[5].disabled)
	assert_false(_screen._cards[3].disabled)


func test_o_convidado_ve_mas_nao_mexe() -> void:
	var net: Online = autofree(Online.new())
	net._playing = true
	net.slot = 1
	Online.live = net
	_open([4, 4] as Array[int])
	assert_eq(_screen._speech.text, ShopScreen.GUEST)
	_tap(_key(KEY_D))
	_press(_key(KEY_E))
	_press(_key(KEY_ENTER))
	_press(_key(KEY_ESCAPE))
	assert_eq([_screen._at, _screen._part, _screen._leaving], [0, 0, 0])
	assert_eq(_taken.size(), 0)
	for card: ShopCard in _screen._cards:
		assert_eq(card.mouse_filter, Control.MOUSE_FILTER_IGNORE)


## A escolha do dono da sala chega igual na máquina de todos.
func test_a_escolha_que_vem_pela_rede_abre_a_parte_e_compra() -> void:
	_open([4, 4] as Array[int])
	_screen._obey(ShopCode.pack(1, 2))
	assert_eq(_screen._part, 1)
	assert_eq(_screen._at, 2)
	assert_eq(_taken, [Vector2i(1, 2)] as Array[Vector2i])
	_screen._obey(ShopCode.pack(0, 9))
	assert_eq(_taken.size(), 1, "cartão que não existe não compra nada")
	_screen._obey(ShopCode.EXIT)
	assert_gt(_screen._leaving, 0)


func test_no_online_o_dono_da_sala_manda_o_comando_antes_de_comprar() -> void:
	var net: Online = autofree(Online.new())
	net._playing = true
	Online.live = net
	_open([4, 4] as Array[int])
	_screen.turn_part(1)
	_screen.press(3)
	assert_eq(_taken.size(), 0, "só compra quando o comando volta para todos")
	var sent: Array[StringName] = ShopCode.actions(ShopCode.pack(1, 3))
	for action: StringName in ShopScreen.PICKS:
		var bit: int = net._taps & 1 << Pilot.ACTIONS.find(action)
		assert_eq(bit != 0, action in sent, action)
