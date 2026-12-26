class_name GameMenu
extends CanvasLayer
## O menu da pausa: opções, teclas, sala online, créditos e sair. Esc, START ou o botão de toque.

signal quit_mission

const WIDTH: float = 470.0
const MARGIN: int = 56
const STEP: float = 0.1
const WIDE: float = 900.0
## Segurar o botão por este tempo recomeça do zero; soltar antes não faz nada.
const HOLD_SECONDS: float = 1.5
const SCROLL_SPEED: float = 700.0

## Com um menu aberto no online, o jogo segue e os botões não chegam ao agente.
static var is_open: bool = false

var in_mission: bool = false
## A equipe da missão, para a ficha do agente; null onde não há equipe.
var squad: Squad
## Aberto pela tela de abertura: voltar fecha, em vez de ir à página principal.
var from_title: bool = false

var _page: Callable
var _panel: PanelContainer = PanelContainer.new()
var _list: VBoxContainer = VBoxContainer.new()
var _shade: TextureRect = TextureRect.new()
var _stopped: bool = false
var _code: String = ""
## Ação que espera a tecla nova; vazia = nenhuma.
var _rebinding: StringName = &""
var _held: float = 0.0
var _hold_button: Button
var _legal: RichTextLabel
var _keys: GridContainer


func _ready() -> void:
	name = "Menu"
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.texture = _dusk()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	# Encostado à esquerda: o clube ou a luta continuam à vista do outro lado.
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = MARGIN
	row.theme = MenuStyle.theme()
	add_child(row)
	_panel.custom_minimum_size.x = WIDTH
	_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	MenuStyle.sew(_panel)
	row.add_child(_panel)
	_panel.add_child(_list)
	_show(false)
	# A raiz ainda está montando a cena: agora ela recusaria o nó da partida.
	_listen_online.call_deferred()
	if DisplayServer.is_touchscreen_available():
		_add_touch_button()
	if not in_mission:
		add_child(BaseTag.layered())


## Escuro do lado do menu, claro do lado do jogo.
func _dusk() -> GradientTexture2D:
	var fade: Gradient = Gradient.new()
	fade.colors = PackedColorArray(
		[Color(0, 0, 0, 0.86), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0.3)]
	)
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = fade
	return texture


func _listen_online() -> void:
	if is_inside_tree():
		Online.hub(get_tree()).changed.connect(_on_online_changed)


func _exit_tree() -> void:
	close()


func _input(event: InputEvent) -> void:
	if not event.is_pressed() or event.is_echo():
		return
	if _rebinding:
		_take_key(event)
		return
	if InventoryScreen.is_open:
		return
	if event.is_action(InventoryScreen.ACTION):
		if open_inventory(Party.by_device(event.device) if _is_pad(event) else null):
			get_viewport().set_input_as_handled()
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


## Abre direto numa página: a tela de abertura usa.
func open_at(page: Callable) -> void:
	open()
	from_title = true
	go(page)


## A bancada com o que o agente tem. Quem abre é o jogador `who`; nulo é o desta máquina.
func open_inventory(who: Pilot = null) -> InventoryScreen:
	return InventoryScreen.open(self, squad, who)


func close() -> void:
	if not visible:
		return
	is_open = false
	from_title = false
	_show(false)
	if _stopped:
		get_tree().paused = false
	_stopped = false


func back() -> void:
	Sfx.once(self, &"ui_back", -8.0)
	if _page == _main_page:
		close()
	elif _page in [_comfort_page, _keys_page]:
		go(options_page)
	elif from_title:
		close()
	else:
		go(_main_page)


## Troca de página e deixa o primeiro item escolhido.
func go(page: Callable) -> void:
	_page = page
	_rebinding = &""
	_held = 0.0
	_hold_button = null
	_legal = null
	_panel.custom_minimum_size.x = WIDE if page in [_keys_page, credits_page] else WIDTH
	_panel.reset_size.call_deferred()
	for child: Node in _list.get_children():
		_list.remove_child(child)
		child.queue_free()
	page.call()
	for node: Node in _list.find_children("*", "Control", true, false):
		var item: Control = node as Control
		if item.focus_mode == Control.FOCUS_ALL and not (item is Button and item.disabled):
			item.grab_focus()
			break


func _show(on: bool) -> void:
	visible = on


func _main_page() -> void:
	_title("PAUSA" if in_mission else "GAS")
	_item("Continuar", close)
	if squad:
		_item("Agente", _to_inventory)
	_item("Jogar online", go.bind(online_page))
	_item("Opções", go.bind(options_page))
	_item("Créditos", go.bind(credits_page))
	if not in_mission and not Online.on():
		_hold_button = _item("Nova carreira (segurar)", _nothing)
	if in_mission:
		_item("Desistir da missão", _give_up, Online.on() and Online.my_slot() > 0)
	_item("Sair do jogo", _quit)


## A ficha do agente virou o inventário: o menu dá lugar a ele.
func _to_inventory() -> void:
	close()
	open_inventory()


func _is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton


func options_page() -> void:
	_title("OPÇÕES")
	_slider("Música", "music")
	_slider("Efeitos", "effects")
	_slider("Interface", "interface")
	_toggle("Tela cheia", "fullscreen")
	_choice("Gráficos", "graphics", GameSettings.GRAPHICS)
	_item("Conforto", go.bind(_comfort_page))
	_item("Teclas", go.bind(_keys_page))
	_item("Voltar", back)


func _comfort_page() -> void:
	_title("CONFORTO")
	_slider("Tremor", "shake")
	_toggle("Vibração", "rumble")
	_toggle("Cenas de morte", "kill_cam")
	_toggle("Menos sangue", "less_gore")
	_item("Voltar", back)


func _keys_page() -> void:
	_title("TECLAS")
	_keys = GridContainer.new()
	_keys.columns = 2
	for action: StringName in KeyBinds.NAMES:
		var button: MenuRow = _item(KeyBinds.NAMES[action], _nothing, false, _keys)
		button.value = _key_text(action)
		button.pressed.connect(_wait_key.bind(action, button))
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 19)
	_list.add_child(_keys)
	_item("Voltar ao padrão", _reset_keys)
	_item("Voltar", back)


func _key_text(action: StringName) -> String:
	return KeyBinds.text(action)


func _wait_key(action: StringName, button: MenuRow) -> void:
	_rebinding = action
	button.value = "aperte"


## Esc ou o controle desistem; tecla que não serve continua esperando.
func _take_key(event: InputEvent) -> void:
	get_viewport().set_input_as_handled()
	var key: InputEventKey = event as InputEventKey
	var quits: bool = key != null and key.physical_keycode == KEY_ESCAPE
	if not quits and not event is InputEventJoypadButton:
		if not KeyBinds.is_bindable(event):
			return
		KeyBinds.bind(_rebinding, event)
	var at: int = KeyBinds.NAMES.keys().find(_rebinding)
	go(_keys_page)
	(_keys.get_child(at) as Button).grab_focus()


func _reset_keys() -> void:
	KeyBinds.reset()
	go(_keys_page)


func credits_page() -> void:
	_title("CRÉDITOS")
	_legal = RichTextLabel.new()
	_legal.custom_minimum_size.y = 400.0
	_legal.add_theme_font_size_override("normal_font_size", 17)
	_legal.text = LegalText.full()
	_list.add_child(_legal)
	_item("Voltar", back)


## O botão segurado e a rolagem dos créditos pelo teclado ou controle.
func _process(delta: float) -> void:
	if _legal:
		var turn: float = Input.get_axis(&"ui_up", &"ui_down")
		_legal.get_v_scroll_bar().value += turn * SCROLL_SPEED * delta
	if _hold_button == null:
		return
	_held = _held + delta if _hold_button.button_pressed else 0.0
	var part: float = clampf(_held / HOLD_SECONDS, 0.0, 1.0)
	_hold_button.modulate = Color.WHITE.lerp(Color(1.0, 0.35, 0.3), part)
	if part >= 1.0:
		_restart_career()


## Larga a run e recomeça da equipe F, sem nada.
func _restart_career() -> void:
	close()
	_hold_button = null
	Session.clear()
	RunSave.erase()
	get_tree().change_scene_to_file(Session.LOBBY)


func online_page() -> void:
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
			_text(code, MenuStyle.LILAC, 44)
			if online.internet_code:
				_text("Nesta rede: " + online.home_code(), MenuStyle.DIM, 20)
			_text("Jogadores: %d de 5" % online.player_count(), MenuStyle.INK, 22)
			_item("Copiar código", DisplayServer.clipboard_set.bind(code))
			_item("Fechar a sala", online.leave)
		_:
			_item("Sair da sala", online.leave)
	if online.notice:
		_text(online.notice, MenuStyle.DIM, 20)
	_item("Voltar", back)


func _code_field() -> void:
	var field: LineEdit = LineEdit.new()
	field.placeholder_text = "Código do amigo"
	field.text = _code
	field.max_length = 12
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
	elif _page == online_page:
		go(online_page)


func _title(text: String) -> void:
	_list.add_child(MenuStyle.painted(text, 52))
	_list.add_child(HSeparator.new())


func _text(text: String, color: Color, font_size: int) -> void:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if font_size < 24:
		label.add_theme_font_override("font", MenuStyle.TEXT)
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	_list.add_child(label)


func _item(text: String, action: Callable, disabled: bool = false, on: Container = null) -> MenuRow:
	var button: MenuRow = MenuRow.new()
	button.text = text
	button.disabled = disabled
	button.pressed.connect(_press.bind(action))
	button.focus_entered.connect(Sfx.once.bind(self, &"ui_move", -12.0))
	(on if on else _list as Container).add_child(button)
	return button


func _press(action: Callable) -> void:
	Sfx.once(self, &"ui_ok", -8.0)
	action.call()


## Volume em dez passos: esquerda e direita mudam.
func _slider(text: String, key: String) -> void:
	var button: MenuRow = _item(text, _nothing)
	var paint: Callable = func() -> void:
		button.pips = Vector2i(roundi(GameSettings.value(key) * 10.0), 10)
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
			Sfx.once(self, &"ui_move", -12.0)
			paint.call()
	)


## Passa por uma lista de níveis, em roda.
func _choice(text: String, key: String, names: Array[String]) -> void:
	var button: MenuRow = _item(text, _nothing)
	var paint: Callable = func() -> void:
		button.value = names[clampi(GameSettings.value(key), 0, names.size() - 1)]
	paint.call()
	button.pressed.connect(
		func() -> void:
			GameSettings.change(key, (int(GameSettings.value(key)) + 1) % names.size())
			GameSettings.apply()
			paint.call()
	)


func _toggle(text: String, key: String) -> void:
	var button: MenuRow = _item(text, _nothing)
	button.value = _yes_or_no(key)
	button.pressed.connect(
		func() -> void:
			GameSettings.change(key, not GameSettings.value(key))
			GameSettings.apply()
			button.value = _yes_or_no(key)
	)


func _yes_or_no(key: String) -> String:
	return "sim" if GameSettings.value(key) else "não"


func _nothing() -> void:
	pass


func _add_touch_button() -> void:
	var corner: CanvasLayer = CanvasLayer.new()
	corner.layer = 6
	var button: Button = Button.new()
	button.text = "II"
	button.theme = MenuStyle.theme()
	button.focus_mode = Control.FOCUS_NONE
	button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	button.offset_left = HudLayout.MENU.position.x
	button.offset_top = HudLayout.MENU.position.y
	button.offset_right = HudLayout.MENU.end.x
	button.offset_bottom = HudLayout.MENU.end.y
	button.pressed.connect(open)
	corner.add_child(button)
	add_child(corner)
