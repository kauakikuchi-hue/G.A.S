class_name PaperScreen
extends CanvasLayer
## Uma escolha entre duas a quatro fichas. O jogo espera, o carimbo bate na escolhida e a
## tela sai sozinha. No online a escolha viaja como a da loja, e todas as máquinas decidem no mesmo
## quadro.

## A folha escolhida, já com o jogo andando de novo; NONE se a tela foi fechada sem escolher.
signal picked(index: int)

const NONE: int = -1
## Ninguém escolhe sem querer com a tecla que já vinha apertada.
const WARM_FRAMES: int = 14
## O tempo de ver o carimbo, e o de sair sem escolher.
const STAMP_FRAMES: int = 38
const LEAVE_FRAMES: int = 10
const GAP: float = 26.0
const PAD: Vector2 = Vector2(38.0, 30.0)
const HEAD: float = 74.0
const FOOT: float = 46.0
const EDGE: float = 14.0

var title: String = ""
## Linha pequena ao lado do título.
var note: String = ""
var papers: Array[Paper] = []
## Quem escolhe. Se ele sair da partida, vale a primeira folha que puder.
var pilot: Pilot
## Se dá para fechar sem escolher.
var can_close: bool = false

var _age: int = 0
var _leaving: int = 0
var _choice: int = NONE
var _at: int = 0
var _paused: bool = false
var _hud: Array[Node] = []
var _steps: StepInput = StepInput.new()
var _root: Control = Control.new()
var _panel: Control = Control.new()
var _cards: Array[PaperCard] = []
var _exit: CapButton = CapButton.new().setup("Voltar", "Esc", "B", 24)


## Abre em cima de `on`. `chooser` nulo é o dono da partida.
static func open(
	on: Node,
	new_title: String,
	new_papers: Array[Paper],
	new_note: String = "",
	chooser: Pilot = null
) -> PaperScreen:
	var screen: PaperScreen = PaperScreen.new()
	screen.title = new_title
	screen.papers = new_papers
	screen.note = new_note
	screen.pilot = chooser if chooser else Pilot.main()
	on.add_child(screen)
	return screen


## Dá para fechar sem escolher.
func closable() -> PaperScreen:
	can_close = true
	_exit.visible = _is_mine()
	return self


func _ready() -> void:
	name = "PaperScreen"
	layer = 11
	process_mode = Node.PROCESS_MODE_ALWAYS
	ShopScreen.is_open = true
	_paused = not get_tree().paused
	get_tree().paused = true
	_steps.pilot = pilot
	for node: Node in get_tree().get_nodes_in_group(ShopScreen.HUD):
		if node.get("visible"):
			node.set("visible", false)
			_hud.append(node)
	_build()
	_select(_first_open())
	Sfx.once(self, &"ui_ok", -8.0)


func _exit_tree() -> void:
	_let_go()


func _physics_process(_delta: float) -> void:
	_age += 1
	if _leaving > 0:
		_leaving -= 1
		if _leaving == 0:
			_let_go()
			picked.emit(_choice)
			queue_free()
		return
	if pilot.is_guest() and pilot not in Party.guests:
		choose(_first_open())
	elif Online.on() and _age > WARM_FRAMES:
		_obey(ShopCode.read(pilot))


func _process(delta: float) -> void:
	_fit()
	_exit.follow_device()
	if not _is_listening():
		return
	var turn: Vector2i = _steps.read(delta)
	if turn.x != 0:
		_go(clampi(_at + turn.x, 0, papers.size() - 1))


func _input(event: InputEvent) -> void:
	KeyBinds.notice(event)
	if not _is_listening() or not event.is_pressed() or event.is_echo():
		return
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var key: InputEventKey = event as InputEventKey
	if not _is_his(event):
		return
	var pad: JoyButton = button.button_index if button else JOY_BUTTON_INVALID
	var code: Key = key.physical_keycode if key else KEY_NONE
	if pad in [JOY_BUTTON_B, JOY_BUTTON_START] or code == KEY_ESCAPE:
		if can_close:
			press(NONE)
	elif pad == JOY_BUTTON_A or (key and event.is_action(&"ui_accept")):
		press(_at)
	elif code >= KEY_1 and code < KEY_1 + papers.size():
		_go(code - KEY_1)
	else:
		return
	get_viewport().set_input_as_handled()


## A escolha feita nesta máquina: a folha, ou NONE para fechar.
func press(index: int) -> void:
	if not _is_mine() or _leaving > 0:
		return
	if Online.on():
		Online.pick(ShopCode.EXIT if index == NONE else ShopCode.pack(0, index))
	elif _age > WARM_FRAMES:
		choose(index)


## A regra: carimba a folha e sai. Folha recusada só treme.
func choose(index: int) -> void:
	if _leaving > 0 or index >= papers.size() or (index == NONE and not can_close):
		return
	if index == NONE:
		_leaving = LEAVE_FRAMES
		Sfx.once(self, &"ui_back", -8.0)
		return
	_select(index)
	if papers[index].refusal:
		_cards[index].shake()
		Sfx.once(self, &"code_bad", -10.0)
		return
	_choice = index
	_leaving = STAMP_FRAMES
	_cards[index].approve()
	Sfx.once(self, &"slam", -9.0)


func cards() -> Array[PaperCard]:
	return _cards


func _is_mine() -> bool:
	return not Online.on() or pilot.slot == Online.my_slot()


func _is_listening() -> bool:
	return _is_mine() and _leaving == 0 and _age > WARM_FRAMES and not GameMenu.is_open


## Na mesma tela, cada um escolhe a sua: o controle de outro não mexe aqui.
func _is_his(event: InputEvent) -> bool:
	if Online.on():
		return true
	var on_pad: bool = event is InputEventJoypadButton
	if pilot.is_guest():
		return on_pad and event.device == pilot.device
	return not on_pad or Party.by_device(event.device) == null


func _obey(code: int) -> void:
	if code == ShopCode.EXIT:
		choose(NONE)
	elif code > 0:
		choose(ShopCode.unpack(code).y)


func _first_open() -> int:
	for i: int in papers.size():
		if papers[i].refusal.is_empty():
			return i
	return 0


func _go(index: int) -> void:
	if index != _at:
		Sfx.once(self, &"ui_move", -12.0)
	_select(index)


func _select(index: int) -> void:
	_at = index
	for i: int in _cards.size():
		_cards[i].is_chosen = i == _at


## Com o mouse, o primeiro clique escolhe a folha e o segundo carimba, como no balcão.
func _on_card(index: int) -> void:
	if not _is_listening() or (pilot.is_guest() and not Online.on()):
		return
	if _at == index:
		press(index)
	else:
		_go(index)


func _let_go() -> void:
	if _paused:
		get_tree().paused = false
	_paused = false
	ShopScreen.is_open = false
	for node: Node in _hud:
		if is_instance_valid(node):
			node.set("visible", true)
	_hud = []


## Cabe na tela mais estreita encolhendo tudo junto.
func _fit() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var part: float = minf(1.0, minf(view.x - EDGE * 2.0, 1e6) / _panel.size.x)
	part = minf(part, (view.y - EDGE * 2.0) / _panel.size.y)
	_panel.scale = Vector2.ONE * part
	_panel.position = (view - _panel.size * part) * 0.5


func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = MenuStyle.theme()
	add_child(_root)
	var dusk: ColorRect = ColorRect.new()
	dusk.color = Color(0.02, 0.018, 0.025, 0.84)
	dusk.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dusk)
	var across: float = papers.size() * (PaperCard.SIZE.x + GAP) - GAP
	_panel.size = Vector2(maxf(across, 620.0), HEAD + PaperCard.SIZE.y + FOOT) + PAD * 2.0
	_root.add_child(_panel)
	var name_line: Label = MenuStyle.painted(title, 44)
	name_line.position = Vector2(PAD.x, PAD.y - 10.0)
	_panel.add_child(name_line)
	var side: Label = Label.new()
	side.text = note
	side.add_theme_color_override("font_color", MenuStyle.DIM)
	side.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	side.position = Vector2(PAD.x, PAD.y + 4.0)
	side.size.x = _panel.size.x - PAD.x * 2.0
	_panel.add_child(side)
	for i: int in papers.size():
		var card: PaperCard = PaperCard.new().setup(papers[i], i)
		var left: float = (_panel.size.x - across) * 0.5 + i * (PaperCard.SIZE.x + GAP)
		card.position = Vector2(left, PAD.y + HEAD)
		card.pressed.connect(_on_card.bind(i))
		if not _is_mine():
			card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_panel.add_child(card)
		_cards.append(card)
	_exit.position = Vector2(PAD.x - 10.0, _panel.size.y - PAD.y - 30.0)
	_exit.size = Vector2(_exit.natural_width(), 40.0)
	_exit.visible = false
	_exit.pressed.connect(func() -> void: press(NONE))
	_panel.add_child(_exit)
	_fit()
