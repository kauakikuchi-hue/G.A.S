class_name ShopScreen
extends CanvasLayer
## A tela de compras: a grade de cartões, o escolhido de perto ao lado e, no lado livre, quem
## atende. O jogo espera. Escolher vira um comando do piloto, então no online todas as máquinas
## compram igual.

signal closed

## Onde estão as setas: nas partes, na grade ou no botão de sair.
enum Zone { PARTS, GRID, EXIT }

const PICKS: Array[StringName] = [&"member_1", &"member_2", &"member_3", &"member_4", &"member_5"]
## O que sai da tela durante as compras.
const HUD: StringName = &"hud"
## Ninguém compra sem querer com a tecla que já vinha apertada.
const WARM_FRAMES: int = 12
## O tempo de a câmera voltar ao mapa.
const LEAVE_FRAMES: int = 24
const SIZE: Vector2 = Vector2(744.0, 600.0)
const MARGIN: float = 24.0
const PAD: float = 22.0
const GRID: Rect2 = Rect2(0.0, 62.0, 444.0, 440.0)
const DETAIL: Rect2 = Rect2(464.0, 62.0, 236.0, 440.0)
const FOOT: Vector2 = Vector2(0.0, 514.0)
const LINE: float = 42.0
const GAP: float = 12.0
## Altura de uma tela 16:9, em que os tamanhos daqui foram medidos.
const TALL: float = 648.0
## Quanto quem atende sai do meio da tela para ficar no lado livre, em alturas de uma tela 16:9.
const ASIDE: float = (SIZE.x + MARGIN) * 0.5 / TALL
const HELLO: Array[String] = ["O que vai ser?", "Voltou inteiro?", "Hoje tem coisa boa."]
const SOLD: Array[String] = ["Boa escolha.", "Esse é dos bons.", "Bom proveito."]
const FRESH: Array[String] = ["Deixa eu ver aqui atrás.", "Tenho mais, calma.", "Freguês exigente."]
const DEAR: String = "Fiado, não."
const USELESS: String = "Isso não te serve."
const TAKEN: String = "Esse você já tem."
const EARLY: String = "Um nível de cada vez."
const EMPTY: String = "É só o que tem."
const GUEST: String = "Quem paga é o dono da sala."

static var is_open: bool = false
static var _visits: int = 0

var _parts: Array[ShopPart] = []
var _part: int = 0
var _stage: ShopStage
var _at: int = 0
var _zone: Zone = Zone.GRID
## O cartão que o último clique escolheu: só o segundo clique nele compra.
var _clicked: int = -1
var _age: int = 0
var _leaving: int = 0
var _paused: bool = false
## A outra tela que abre quando esta terminar de sair.
var _door: Callable
var _steps: StepInput = StepInput.new()
var _root: Control = Control.new()
var _panel: PanelContainer = PanelContainer.new()
var _body: Control = Control.new()
var _bubble: SpeechBubble = SpeechBubble.new()
var _speech: Label = Label.new()
var _purse: Label = Label.new()
var _detail: CardDetail = CardDetail.new()
var _tabs: Array[CapButton] = []
var _exit: CapButton = CapButton.new().setup("Sair", "Esc", "B", 24)
var _cards: Array[ShopCard] = []
## Os cartões como foram pintados da última vez.
var _shown: Array[ShopRow] = []
var _hud: Array[Node] = []


## Os comandos que valem com a tela aberta, um bit por ação.
static func pick_mask() -> int:
	var mask: int = 0
	for action: StringName in PICKS:
		mask |= 1 << Pilot.ACTIONS.find(action)
	return mask


## Quantas vezes esta tela é mais alta que a 16:9: a câmera abre este tanto, e quem atende fica do
## mesmo tamanho, no mesmo lugar.
static func stretch(view: Viewport) -> float:
	return view.get_visible_rect().size.y / TALL


func setup(parts: Array[ShopPart], stage: ShopStage = null) -> ShopScreen:
	_parts = parts
	_stage = stage
	return self


func _ready() -> void:
	name = "ShopScreen"
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_open = true
	_paused = not get_tree().paused
	get_tree().paused = true
	_build()
	_clear_view()
	_open_part(_first_with_cards())
	_visits += 1
	_say(HELLO[_visits % HELLO.size()] if _is_buyer() else GUEST)
	_slide(true)
	Sfx.once(self, &"ui_ok", -8.0)


func _exit_tree() -> void:
	is_open = false
	for layer_node: Node in _hud:
		if is_instance_valid(layer_node):
			layer_node.set("visible", true)
	if is_instance_valid(_stage) and _leaving == 0:
		_stage.close()
	if _paused:
		get_tree().paused = false
	_paused = false


func _physics_process(_delta: float) -> void:
	_age += 1
	if _leaving > 0:
		_leaving -= 1
		if _leaving == 0:
			_stage = null
			closed.emit()
			if _door.is_valid():
				tree_exited.connect(_door, CONNECT_DEFERRED)
			queue_free()
		return
	if _age <= WARM_FRAMES:
		return
	if Online.on():
		_obey(ShopCode.read(Pilot.main()))
	if not _is_listening():
		return
	# O cartão não mostra número: 1 a 5 valem como o clique, e a primeira vez só escolhe.
	for i: int in mini(PICKS.size(), _shown.size()):
		if Input.is_action_just_pressed(PICKS[i]):
			_on_card(i)
			return


func _process(delta: float) -> void:
	for button: CapButton in _tabs + [_exit, _detail.button()]:
		button.follow_device()
	if _stage and _stage.speaks():
		_bubble.point_at(_stage.mouth())
	if not _is_listening():
		return
	var turn: Vector2i = _steps.read(delta)
	if turn != Vector2i.ZERO:
		walk(turn)


func _input(event: InputEvent) -> void:
	KeyBinds.notice(event)
	if not _is_listening() or not event.is_pressed() or event.is_echo():
		return
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var key: InputEventKey = event as InputEventKey
	var pad: JoyButton = button.button_index if button else JOY_BUTTON_INVALID
	var code: Key = key.physical_keycode if key else KEY_NONE
	if pad in [JOY_BUTTON_B, JOY_BUTTON_START] or code == KEY_ESCAPE:
		press(_shown.size())
	elif pad == JOY_BUTTON_A or event.is_action(&"ui_accept"):
		_accept()
	elif pad == JOY_BUTTON_LEFT_SHOULDER or code == KEY_Q:
		turn_part(-1)
	elif pad == JOY_BUTTON_RIGHT_SHOULDER or code == KEY_E:
		turn_part(1)
	else:
		return
	get_viewport().set_input_as_handled()


## O cartão escolhido nesta máquina; o lugar depois do último é sair. No online a escolha viaja
## como comando e volta para todos.
func press(index: int) -> void:
	if not _is_buyer() or index > _shown.size():
		return
	if Online.on():
		Online.pick(ShopCode.EXIT if index == _shown.size() else ShopCode.pack(_part, index))
	elif _age > WARM_FRAMES:
		choose(index)


## A regra: leva o cartão, ou sai se for o lugar depois do último.
func choose(index: int) -> void:
	if _leaving > 0 or index > _shown.size():
		return
	if index == _shown.size():
		_leave()
		return
	_select(index)
	var row: ShopRow = _shown[index]
	if not _parts[_part].choose.call(index):
		_deny(index, row)
		return
	if row.restocks:
		_restock()
		return
	Sfx.once(self, _parts[_part].sound, _parts[_part].volume_db)
	_say(SOLD[_age % SOLD.size()])
	_cards[index].pop()
	if _stage:
		_stage.hand_over()
	_paint()


## Um passo das setas.
func walk(turn: Vector2i) -> void:
	_clicked = -1
	match _zone:
		Zone.PARTS:
			if turn.x != 0:
				turn_part(turn.x)
				_enter(Zone.PARTS)
			elif turn.y > 0:
				_enter(Zone.GRID)
		Zone.EXIT:
			if turn.y < 0:
				_enter(Zone.GRID)
		Zone.GRID:
			var to: int = CardGrid.step(_at, turn, _shown.size(), _parts[_part].columns)
			if to >= 0:
				_go(to)
			elif to == CardGrid.BELOW:
				_enter(Zone.EXIT)
			elif _parts.size() > 1:
				_enter(Zone.PARTS)


## Passa para a parte vizinha, sem dar a volta.
func turn_part(way: int) -> void:
	_go_part(clampi(_part + way, 0, _parts.size() - 1))


## Quem compra é o dono da tela; no online, o dono da sala.
func _is_buyer() -> bool:
	return Online.my_slot() == 0


## Se os botões desta máquina valem agora.
func _is_listening() -> bool:
	return _is_buyer() and _leaving == 0 and not GameMenu.is_open


## A escolha que chegou pela rede: a parte, o cartão, ou sair.
func _obey(code: int) -> void:
	if code == 0:
		return
	if code == ShopCode.EXIT:
		choose(_shown.size())
		return
	var picked: Vector2i = ShopCode.unpack(code)
	if picked.x >= _parts.size():
		return
	if _parts[picked.x].door.is_valid():
		_walk_out(picked.x)
		return
	if picked.x != _part:
		_open_part(picked.x)
	if picked.y < _shown.size():
		choose(picked.y)


func _accept() -> void:
	match _zone:
		Zone.PARTS:
			_enter(Zone.GRID)
		Zone.EXIT:
			press(_shown.size())
		Zone.GRID:
			press(_at)


## O primeiro clique escolhe; outro no mesmo cartão leva.
func _on_card(index: int) -> void:
	if _clicked == index:
		press(index)
		return
	_go(index)
	_clicked = index


func _go(index: int) -> void:
	if index != _at or _zone != Zone.GRID:
		Sfx.once(self, &"ui_move", -12.0)
	_select(index)


func _go_part(index: int) -> void:
	if index == _part:
		return
	if _parts[index].door.is_valid():
		_press_door(index)
		return
	Sfx.once(self, &"ui_move", -12.0)
	_open_part(index)


## A aba que é outra tela. No online ela viaja como um cartão: abre no mesmo quadro para todos.
func _press_door(index: int) -> void:
	if Online.on():
		Online.pick(ShopCode.pack(index, 0))
	elif _age > WARM_FRAMES:
		_walk_out(index)


func _walk_out(index: int) -> void:
	if _leaving == 0:
		_door = _parts[index].door
		_leave()


func _first_with_cards() -> int:
	for i: int in _parts.size():
		if not _parts[i].door.is_valid():
			return i
	return 0


func _enter(zone: Zone) -> void:
	if zone != _zone:
		Sfx.once(self, &"ui_move", -12.0)
	_zone = zone
	_mark()


func _open_part(index: int) -> void:
	_part = index
	_clicked = -1
	_shown = _parts[index].list()
	_lay_cards()
	_paint()
	_select(0)


func _select(index: int) -> void:
	_at = index
	_zone = Zone.GRID
	_mark()
	_detail.put(_shown[_at], _is_buyer())
	if _stage:
		_stage.pick(_shown[_at])


func _mark() -> void:
	for i: int in _cards.size():
		_cards[i].is_chosen = i == _at and _zone == Zone.GRID
	for i: int in _tabs.size():
		_tabs[i].is_lit = i == _part
		_tabs[i].is_faint = i != _part
	_exit.is_lit = _zone == Zone.EXIT


func _deny(index: int, row: ShopRow) -> void:
	Sfx.once(self, &"code_bad", -10.0)
	_say(_refusal(row))
	if _stage:
		_stage.refuse()
	_cards[index].shake()


func _refusal(row: ShopRow) -> String:
	match row.look():
		ShopRow.Look.DEAR:
			return DEAR
		ShopRow.Look.OWNED:
			return TAKEN
	if row.restocks:
		return EMPTY
	return EARLY if row.level > 0 else USELESS


## Tudo muda: cartões novos, com a escolha ainda na troca, para quem quer pedir de novo.
func _restock() -> void:
	Sfx.once(self, &"buy", -9.0)
	_say(FRESH[_age % FRESH.size()])
	if _stage:
		_stage.restock()
	_open_part(_part)
	var last: int = _shown.size() - 1
	if _shown[last].restocks:
		_select(last)


func _leave() -> void:
	_leaving = LEAVE_FRAMES
	Sfx.once(self, &"ui_back", -8.0)
	_slide(false)
	if _stage:
		_stage.close()


func _paint() -> void:
	_shown = _parts[_part].list()
	_purse.text = _parts[_part].purse_text()
	for i: int in _shown.size():
		_cards[i].row = _shown[i]
	_detail.put(_shown[mini(_at, _shown.size() - 1)], _is_buyer())


## O balão cresce do lado de quem fala e a frase aparece letra por letra.
func _say(text: String) -> void:
	_speech.text = text
	_speech.visible_ratio = 0.0
	_bubble.fit()
	_bubble.scale = Vector2(0.86, 0.7)
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_speech, "visible_ratio", 1.0, 0.016 * text.length())
	tween.tween_property(_bubble, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)


## A janela entra pela direita com a câmera ainda chegando, e sai antes de ela voltar.
func _slide(enter: bool) -> void:
	var away: float = SIZE.x + MARGIN * 2.0
	var tween: Tween = create_tween().set_parallel()
	if enter:
		_panel.offset_transform_enabled = true
		_panel.offset_transform_position = Vector2(away, 0.0)
		_bubble.modulate.a = 0.0
		tween.tween_property(_bubble, "modulate:a", 1.0, 0.15).set_delay(0.45)
	else:
		tween.tween_property(_bubble, "modulate:a", 0.0, 0.1)
	(
		tween
		. tween_property(
			_panel, "offset_transform_position:x", 0.0 if enter else away, 0.38 if enter else 0.22
		)
		. set_trans(Tween.TRANS_CUBIC)
		. set_ease(Tween.EASE_OUT if enter else Tween.EASE_IN)
		. set_delay(0.2 if enter else 0.0)
	)


## Some com os painéis do jogo enquanto a tela durar.
func _clear_view() -> void:
	for node: Node in get_tree().get_nodes_in_group(HUD):
		if node.get("visible"):
			node.set("visible", false)
			_hud.append(node)
	if _stage:
		_stage.open()


func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = MenuStyle.theme()
	add_child(_root)
	var edge: StyleBoxFlat = MenuStyle.chip_box(Color.TRANSPARENT, 0)
	edge.set_content_margin_all(PAD)
	_panel.add_theme_stylebox_override("panel", edge)
	_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_panel.offset_left = -SIZE.x - MARGIN
	_panel.offset_right = -MARGIN
	_panel.offset_top = -SIZE.y * 0.5
	_panel.offset_bottom = SIZE.y * 0.5
	MenuStyle.sew(_panel)
	_root.add_child(_panel)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(_body)
	_build_head()
	_detail.position = DETAIL.position
	_detail.size = DETAIL.size
	_detail.confirmed.connect(func() -> void: press(_at))
	_body.add_child(_detail)
	_build_foot()
	_bubble.visible = _stage != null and _stage.speaks()
	_bubble.setup(_speech)
	_root.add_child(_bubble)


## O nome da parte, ou uma aba para cada, e o que há para gastar.
func _build_head() -> void:
	var room: float = SIZE.x - PAD * 2.0
	if _parts.size() == 1:
		_body.add_child(MenuStyle.painted(_parts[0].title, 38))
	var left: float = 0.0
	for i: int in _parts.size() if _parts.size() > 1 else 0:
		var last: bool = i == _parts.size() - 1
		var tab: CapButton = CapButton.new().setup(
			_parts[i].title, "E" if last else "Q", "RB" if last else "LB", 25
		)
		tab.position = Vector2(left, 0.0)
		tab.size = Vector2(tab.natural_width(), LINE)
		tab.pressed.connect(_go_part.bind(i))
		_only_for_buyer(tab)
		left += tab.size.x + 10.0
		_body.add_child(tab)
		_tabs.append(tab)
	_purse.add_theme_font_size_override("font_size", 30)
	_purse.add_theme_color_override("font_color", Coin.COLOR)
	_purse.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_purse.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_purse.position = Vector2(left, 0.0)
	_purse.size = Vector2(room - left, LINE)
	_purse.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(_purse)
	var seam: ColorRect = ColorRect.new()
	seam.color = Color(MenuStyle.INK, 0.16)
	seam.position = Vector2(0.0, 51.0)
	seam.size = Vector2(room, 2.0)
	seam.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(seam)


func _build_foot() -> void:
	_exit.position = FOOT
	_exit.size = Vector2(_exit.natural_width() + 20.0, LINE)
	_exit.pressed.connect(func() -> void: press(_shown.size()))
	_exit.visible = _is_buyer()
	_body.add_child(_exit)
	if not _is_buyer():
		var note: Label = Label.new()
		note.text = GUEST
		note.position = FOOT
		note.add_theme_color_override("font_color", MenuStyle.DIM)
		_body.add_child(note)


func _lay_cards() -> void:
	for card: ShopCard in _cards:
		_body.remove_child(card)
		card.queue_free()
	_cards = []
	var part: ShopPart = _parts[_part]
	var lines: int = maxi(part.lines, CardGrid.rows_of(_shown.size(), part.columns))
	var shape: Vector2 = Vector2(part.columns, lines)
	var each: Vector2 = (GRID.size - (shape - Vector2.ONE) * GAP) / shape
	for i: int in part.columns * lines:
		var card: ShopCard = ShopCard.new()
		card.position = (
			GRID.position + Vector2(i % part.columns, i / part.columns) * (each + Vector2.ONE * GAP)
		)
		card.size = each
		card.row = _shown[i] if i < _shown.size() else null
		card.pressed.connect(_on_card.bind(i))
		_only_for_buyer(card)
		_body.add_child(card)
		_cards.append(card)


func _only_for_buyer(button: Button) -> void:
	if not _is_buyer():
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
