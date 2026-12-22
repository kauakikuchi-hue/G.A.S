class_name GameMenu
extends CanvasLayer
## O menu da pausa: opções, sala online e sair. Esc, START ou o botão de toque.

signal quit_mission

const WIDTH: float = 460.0
const STEP: float = 0.1

## Com um menu aberto no online, o jogo segue e os botões não chegam ao agente.
static var is_open: bool = false

var in_mission: bool = false

var _page: Callable
var _panel: PanelContainer = PanelContainer.new()
var _list: VBoxContainer = VBoxContainer.new()
var _shade: ColorRect = ColorRect.new()
var _stopped: bool = false
var _code: String = ""


func _ready() -> void:
	name = "Menu"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color(0.0, 0.0, 0.0, 0.55)
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	var middle: CenterContainer = CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	middle.theme = MenuStyle.theme()
	add_child(middle)
	_panel.custom_minimum_size.x = WIDTH
	middle.add_child(_panel)
	_panel.add_child(_list)
	_show(false)
	# A raiz ainda está montando a cena: agora ela recusaria o nó da partida.
	_listen_online.call_deferred()
	if DisplayServer.is_touchscreen_available():
		_add_touch_button()


func _listen_online() -> void:
	if is_inside_tree():
		Online.hub(get_tree()).changed.connect(_on_online_changed)


func _exit_tree() -> void:
	close()


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var key: InputEventKey = event as InputEventKey
	var starts: bool = (
		button != null
		and button.button_index == JOY_BUTTON_START
		and Party.is_main_pad(button.device)
	)
	var backs: bool = button != null and button.button_index == JOY_BUTTON_B
	var escapes: bool = key != null and key.physical_keycode == KEY_ESCAPE
	if not is_open:
		if starts or escapes:
			open()
			get_viewport().set_input_as_handled()
	elif starts or backs or escapes:
		get_viewport().set_input_as_handled()
		back()


func open() -> void:
	if is_open:
		return
	is_open = true
	_show(true)
	if not Online.on() and not get_tree().paused:
		_stopped = true
		get_tree().paused = true
	go(_main_page)


func close() -> void:
	if not visible:
		return
	is_open = false
	_show(false)
	if _stopped:
		get_tree().paused = false
	_stopped = false


func back() -> void:
	Sfx.once(self, &"ui_back", -8.0)
	if _page == _main_page:
		close()
	else:
		go(_main_page)


## Troca de página e deixa o primeiro item escolhido.
func go(page: Callable) -> void:
	_page = page
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	page.call()
	for child: Node in _list.get_children():
		var item: Control = child as Control
		if item.focus_mode == Control.FOCUS_ALL and not (item is Button and item.disabled):
			item.grab_focus()
			break


func _show(on: bool) -> void:
	visible = on


func _main_page() -> void:
	_title("PAUSA" if in_mission else "GAS")
	_item("Continuar", close)
	_item("Jogar online", go.bind(_online_page))
	_item("Opções", go.bind(_options_page))
	if in_mission:
		_item("Desistir da missão", _give_up, Online.on() and Online.my_slot() > 0)
	_item("Sair do jogo", _quit)


func _options_page() -> void:
	_title("OPÇÕES")
	_slider("Música", "music")
	_slider("Efeitos", "effects")
	_toggle("Tela cheia", "fullscreen")
	_toggle("Cenas de morte", "kill_cam")
	_toggle("Menos sangue", "less_gore")
	_item("Voltar", go.bind(_main_page))


func _online_page() -> void:
	var online: Online = Online.hub(get_tree())
	_title("JOGAR ONLINE")
	match online.state:
		Online.State.OFF:
			_item("Abrir sala para a internet", online.host.bind(true))
			_item("Abrir sala nesta rede", online.host.bind(false))
			_code_field()
		Online.State.HOST:
			var code: String = online.internet_code
			if code.is_empty():
				code = online.home_code()
			_text("Código da sala", MenuStyle.DIM, 20)
			_text(code, MenuStyle.BRASS, 44)
			if online.internet_code:
				_text("Nesta rede: " + online.home_code(), MenuStyle.DIM, 20)
			_text("Jogadores: %d de 5" % online.player_count(), MenuStyle.INK, 22)
			_item("Copiar código", DisplayServer.clipboard_set.bind(code))
			_item("Fechar a sala", online.leave)
		_:
			_item("Sair da sala", online.leave)
	if online.notice:
		_text(online.notice, MenuStyle.DIM, 20)
	_item("Voltar", go.bind(_main_page))


func _code_field() -> void:
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "Código do amigo"
	field.text = _code
	field.max_length = 12
	field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	field.text_changed.connect(func(text: String) -> void: _code = text)
	field.text_submitted.connect(func(_text: String) -> void: _join())
	_list.add_child(field)
	_item("Entrar na sala", _join)


func _join() -> void:
	Online.hub(get_tree()).join(_code)


func _give_up() -> void:
	close()
	quit_mission.emit()


func _quit() -> void:
	Online.hub(get_tree()).leave()
	get_tree().quit()


func _on_online_changed() -> void:
	if not is_open:
		return
	if Online.on() and Online.my_slot() > 0:
		close()
	elif _page == _online_page:
		go(_online_page)


func _title(text: String) -> void:
	_text(text, MenuStyle.BRASS, 40)


func _text(text: String, color: Color, font_size: int) -> void:
	var label: Label = Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_list.add_child(label)


func _item(text: String, action: Callable, disabled: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.disabled = disabled
	button.pressed.connect(_press.bind(action))
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(Sfx.once.bind(self, &"ui_move", -12.0))
	_list.add_child(button)
	return button


func _press(action: Callable) -> void:
	Sfx.once(self, &"ui_ok", -8.0)
	action.call()


## Volume em dez passos: esquerda e direita mudam.
func _slider(text: String, key: String) -> void:
	var button: Button = _item("", Callable(self, "_nothing"))
	var paint: Callable = func() -> void:
		var level: int = roundi(GameSettings.value(key) * 10.0)
		button.text = "%s  %s%s" % [text, "●".repeat(level), "○".repeat(10 - level)]
	paint.call()
	button.gui_input.connect(
		func(event: InputEvent) -> void:
			var turn: float = 0.0
			if event.is_action_pressed(&"ui_right", true):
				turn = STEP
			elif event.is_action_pressed(&"ui_left", true):
				turn = -STEP
			elif event is InputEventMouseButton and event.is_pressed():
				var at: float = (event as InputEventMouseButton).position.x
				turn = STEP if at > button.size.x * 0.5 else -STEP
			if turn == 0.0:
				return
			button.accept_event()
			GameSettings.change(key, clampf(GameSettings.value(key) + turn, 0.0, 1.0))
			GameSettings.apply()
			Sfx.once(self, &"ui_move", -6.0)
			paint.call()
	)


func _toggle(text: String, key: String) -> void:
	var button: Button = Button.new()
	button.text = _toggle_text(text, key)
	button.mouse_entered.connect(button.grab_focus)
	button.focus_entered.connect(Sfx.once.bind(self, &"ui_move", -12.0))
	button.pressed.connect(
		func() -> void:
			Sfx.once(self, &"ui_ok", -8.0)
			GameSettings.change(key, not GameSettings.value(key))
			GameSettings.apply()
			button.text = _toggle_text(text, key)
	)
	_list.add_child(button)


func _toggle_text(text: String, key: String) -> String:
	return "%s: %s" % [text, "sim" if GameSettings.value(key) else "não"]


func _nothing() -> void:
	pass


func _add_touch_button() -> void:
	var corner: CanvasLayer = CanvasLayer.new()
	corner.layer = 6
	var button: Button = Button.new()
	button.text = "II"
	button.theme = MenuStyle.theme()
	button.focus_mode = Control.FOCUS_NONE
	button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	button.position.y = 56.0
	button.custom_minimum_size = Vector2(64.0, 52.0)
	button.pressed.connect(open)
	corner.add_child(button)
	add_child(corner)
