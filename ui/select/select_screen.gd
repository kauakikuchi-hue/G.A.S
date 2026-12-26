class_name SelectScreen
extends CanvasLayer
## "QUEM VAI?": cinco números, cinco vagas, como na escolha de cavaleiro do Castle Crashers. Cada
## um na sua, todos ao mesmo tempo; quando todos carimbam, a tela sai sozinha. No online a escolha
## viaja como a da loja, e todas as máquinas decidem no mesmo quadro.

## A tela começou a sair. Falso = voltaram sem decidir.
signal parting(chosen: bool)
## Já saiu e o jogo anda de novo.
signal closed(chosen: bool)

const ART: Texture2D = preload("res://ui/title/capa.jpg")
const BACKDROP: Shader = preload("res://ui/select/backdrop.gdshader")
const MARKERS: MarkerSettings = preload("res://data/agent_markers.tres")
const U: float = SelectSlot.UNIT
## Ninguém confirma sem querer com a tecla que já vinha apertada.
const WARM_FRAMES: int = 14
## O tempo de ver o último carimbo. Dá para desistir até o fim dele.
const CALM_FRAMES: int = 44
const LEAVE_FRAMES: int = 16
## Quadros até desistir de um passo que a rede perdeu.
const ECHO_FRAMES: int = 45
const TITLE: String = "QUEM VAI?"
const CALL: String = "START"
## Medidas do desenho de 1920x1080.
const EDGE: float = 52.0
const GAP: float = 24.0
const HEAD: float = 154.0
const FOOT: float = 90.0
const WIDEST: float = 440.0
const TALLEST: float = 1056.0
const LINE: float = 40.0

## Quem o dono da tela comanda agora: é ele que vira o número escolhido.
var agent: AgentCube
var table: SelectTable = SelectTable.new()

var _map: Node
var _age: int = 0
var _calm: int = 0
var _leaving: int = 0
var _chosen: bool = false
var _paused: bool = false
## Ordens deste quadro nesta máquina: lugar -> `SelectCode`.
var _orders: Dictionary[int, int] = {}
var _steps: Dictionary[int, StepInput] = {}
## No online, o número que já mostro enquanto a rede não devolve o passo; zero = nenhum.
var _ahead: int = 0
var _ahead_left: int = 0
## De que lado cada um veio, para o retrato correr para o lado certo.
var _ways: Dictionary[int, int] = {}
## A run como estava ao abrir: de onde saem as fichas.
var _run: Dictionary = {}
var _files: Dictionary[int, RecruitFile] = {}
## Vaga -> número da IA que está nela.
var _crew: Dictionary[int, int] = {}
var _hud: Array[Node] = []
var _slots: Array[SelectSlot] = []
var _root: Control = Control.new()
var _heading: Label = MenuStyle.painted(TITLE, 62)
var _team: Label = Label.new()
var _money: Label = Label.new()
var _count: Control = Control.new()
var _exit: CapButton = CapButton.new().setup("Voltar", "Esc", "B", 18)


## Abre em cima do mapa. `who` é o agente do dono da partida.
static func open(map: Node, who: AgentCube) -> SelectScreen:
	var screen: SelectScreen = SelectScreen.new()
	screen.agent = who
	screen._map = map
	map.add_child(screen)
	return screen


func _ready() -> void:
	name = "SelectScreen"
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS
	# No online, com uma tela aberta só viaja a escolha pronta.
	ShopScreen.is_open = true
	_paused = not get_tree().paused
	get_tree().paused = true
	for node: Node in get_tree().get_nodes_in_group(ShopScreen.HUD):
		if node.get("visible"):
			node.set("visible", false)
			_hud.append(node)
	Session.store(agent)
	_run = Session.export_run()
	table.sit(0, agent.number())
	_seat_guests()
	_build()
	get_viewport().size_changed.connect(_lay)
	_lay()
	_refresh()
	_deal()
	Sfx.once(self, &"ui_ok", -8.0)


func _exit_tree() -> void:
	_let_go()


func _physics_process(_delta: float) -> void:
	_age += 1
	if _leaving > 0:
		_leaving -= 1
		if _leaving == 0:
			_let_go()
			closed.emit(_chosen)
			queue_free()
		return
	_seat_guests()
	if Online.on() and _age > WARM_FRAMES:
		_listen_net()
	_play_orders()
	_refresh()
	_calm = _calm + 1 if table.is_settled() else 0
	if _calm >= CALM_FRAMES:
		_part(true)


func _process(delta: float) -> void:
	_exit.follow_device()
	if not _is_listening():
		return
	for slot: int in _local_slots():
		if not _steps.has(slot):
			_steps[slot] = StepInput.new()
			_steps[slot].pilot = _pilot_of(slot)
		var turn: Vector2i = _steps[slot].read(delta)
		if turn.y != 0:
			step(slot, turn.y)


func _input(event: InputEvent) -> void:
	if GameMenu.is_open or event is InputEventMouse or event is InputEventScreenDrag:
		return
	KeyBinds.notice(event)
	if event is InputEventScreenTouch:
		return
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var key: InputEventKey = event as InputEventKey
	if event is InputEventJoypadMotion:
		_learn_pad(event)
		return
	if _is_listening() and event.is_pressed() and not event.is_echo():
		if button:
			_on_pad(event, button.device, button.button_index)
		elif key:
			_on_key(event, key.physical_keycode)
	get_viewport().set_input_as_handled()


## Um passo na vaga deste lugar, nesta máquina.
func step(slot: int, way: int) -> void:
	if table.is_ready(slot) or not table.at.has(slot):
		return
	_ways[slot] = way
	_go(slot, SelectTable.beside(number_at(slot), way))
	if _slots.size() > slot:
		_slots[slot].nudge(way)


## Confirma o número em que este lugar está parado.
func confirm(slot: int) -> void:
	if not table.is_ready(slot):
		_order(slot, SelectCode.confirm(number_at(slot)))


## Um passo para trás: solta o número, ou volta sem escolher.
func back(slot: int) -> void:
	if table.is_ready(slot):
		_order(slot, SelectCode.UNDO)
	elif slot == 0:
		_order(slot, SelectCode.EXIT)


## O controle sem dono entra na partida, na primeira vaga livre.
func join(device: int) -> void:
	var pilot: Pilot = Party.join(device)
	if pilot:
		_seat_guests()
		Sfx.once(self, &"ui_ok", -8.0)


## O número que a vaga deste lugar mostra.
func number_at(slot: int) -> int:
	if _ahead > 0 and Online.on() and slot == Online.my_slot():
		return _ahead
	# Escolher e confirmar no mesmo quadro: vale o número que acabou de ser escolhido.
	var asked: int = SelectCode.number_of(_orders.get(slot, 0))
	return asked if asked > 0 else table.at.get(slot, 0)


func slots() -> Array[SelectSlot]:
	return _slots


func is_leaving() -> bool:
	return _leaving > 0


func _is_listening() -> bool:
	return _leaving == 0 and _age > WARM_FRAMES and not GameMenu.is_open


## Quem responde aos botões desta máquina: no online, só o meu lugar.
func _local_slots() -> Array[int]:
	if Online.on():
		return [Online.my_slot()]
	var found: Array[int] = []
	found.assign(table.at.keys())
	return found


func _pilot_of(slot: int) -> Pilot:
	if Online.on() or slot == 0:
		return Pilot.main()
	for pilot: Pilot in Party.guests:
		if pilot.slot == slot:
			return pilot
	return Pilot.main()


## Quem chegou senta, quem saiu levanta.
func _seat_guests() -> void:
	var here: Array[int] = [0]
	for pilot: Pilot in Party.guests:
		here.append(pilot.slot)
		if not table.at.has(pilot.slot):
			table.sit(pilot.slot, Party.wishes.get(pilot.slot, 0))
	for slot: int in table.at.keys():
		if slot not in here:
			table.rise(slot)
			_steps.erase(slot)


func _on_pad(event: InputEvent, device: int, button: JoyButton) -> void:
	var slot: int = _slot_of_pad(device)
	if slot < 0:
		if button in [JOY_BUTTON_START, JOY_BUTTON_A]:
			join(device)
		else:
			_learn_pad(event)
		return
	match button:
		JOY_BUTTON_A:
			confirm(slot)
		JOY_BUTTON_B:
			if slot == 0 or table.is_ready(slot):
				back(slot)
		JOY_BUTTON_START:
			if slot == 0 or Online.on():
				confirm(slot)
			else:
				Sfx.once(self, &"ui_back", -8.0)
				Party.leave(Party.by_device(device))
		JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN:
			# Sozinho, o direcional já chega pelas setas da interface.
			if not Online.on() and not Party.guests.is_empty():
				step(slot, -1 if button == JOY_BUTTON_DPAD_UP else 1)


func _on_key(event: InputEvent, code: Key) -> void:
	var slot: int = Online.my_slot()
	if code == KEY_ESCAPE:
		back(slot)
	elif code >= KEY_1 and code < KEY_1 + Squad.SIZE:
		_jump(slot, code - KEY_1 + 1)
	elif event.is_action(&"ui_accept"):
		confirm(slot)


## De quem é este controle; -1 se de ninguém ainda.
func _slot_of_pad(device: int) -> int:
	if Online.on():
		return Online.my_slot()
	var guest: Pilot = Party.by_device(device)
	if guest:
		return guest.slot
	return 0 if device == Party.main_pad else -1


## O dono da tela largou o teclado e pegou um controle. Se ele já tem um, este é de outra pessoa.
func _learn_pad(event: InputEvent) -> void:
	if Party.main_pad == Pilot.NO_DEVICE and not Online.on():
		Party.notice(event)


func _jump(slot: int, number: int) -> void:
	if table.is_ready(slot) or number == number_at(slot):
		return
	_ways[slot] = 1 if number > number_at(slot) else -1
	_go(slot, number)


func _go(slot: int, number: int) -> void:
	Sfx.once(self, &"ui_move", -12.0)
	if Online.on():
		_ahead = number
		_ahead_left = ECHO_FRAMES
	_order(slot, SelectCode.point(number))


func _order(slot: int, code: int) -> void:
	if not Online.on():
		_orders[slot] = code
	elif slot == Online.my_slot():
		Online.pick(code)


func _listen_net() -> void:
	_orders = {}
	_orders[0] = ShopCode.read(Pilot.main())
	for pilot: Pilot in Party.guests:
		_orders[pilot.slot] = ShopCode.read(pilot)
	_ahead_left -= 1
	if _ahead_left <= 0 or table.at.get(Online.my_slot(), 0) == _ahead:
		_ahead = 0


## A regra do quadro, igual em todas as máquinas.
func _play_orders() -> void:
	var orders: Dictionary[int, int] = _orders
	_orders = {}
	if orders.get(0, 0) == SelectCode.EXIT and not table.is_ready(0):
		_part(false)
		return
	var ready_before: Dictionary[int, bool] = {}
	for slot: int in table.at:
		ready_before[slot] = table.is_ready(slot)
	for slot: int in table.obey(orders):
		Sfx.once(self, &"code_bad", -10.0)
		_slots[slot].refuse()
		if slot == Online.my_slot():
			_ahead = 0
	for slot: int in table.at:
		if table.is_ready(slot) and not ready_before[slot]:
			Sfx.once(self, &"slam", -9.0)
		elif ready_before[slot] and not table.is_ready(slot):
			Sfx.once(self, &"ui_back", -8.0)


func _part(chosen: bool) -> void:
	_chosen = chosen
	_leaving = LEAVE_FRAMES
	if chosen:
		_apply()
	else:
		Sfx.once(self, &"ui_back", -8.0)
	parting.emit(chosen)
	create_tween().tween_property(_root, "modulate:a", 0.0, 0.24)


## O dono da partida vira o número dele; o dos convidados vale na base e na missão.
func _apply() -> void:
	for slot: int in table.at:
		Party.wishes[slot] = table.at[slot]
	HubScreens.keep(_map, agent, LockerShelf.become(agent, table.at[0] - 1))


func _let_go() -> void:
	if _paused:
		get_tree().paused = false
	_paused = false
	ShopScreen.is_open = false
	for node: Node in _hud:
		if is_instance_valid(node):
			node.set("visible", true)
	_hud = []


## Põe em cada vaga quem está nela agora.
func _refresh() -> void:
	var letter: String = agent.tag.right(1)
	var open_calls: int = _calls()
	_count_crew()
	for i: int in _slots.size():
		if table.at.has(i):
			var way: int = _ways.get(i, 1)
			var color: Color = MARKERS.guest_colors[i - 1] if i > 0 else MARKERS.player_color
			var shown: RecruitFile = _file_of(number_at(i))
			var taken: bool = table.owner_of(shown.number) not in [-1, i]
			_slots[i].person("J%d" % (i + 1), color, shown, letter, table.is_ready(i), taken, way)
		elif open_calls > 0:
			open_calls -= 1
			_slots[i].waiting(_call_text())
		else:
			_slots[i].machine(_file_of(_crew[i]), letter)
	_count.queue_redraw()


## Quantas vagas esperam gente: uma por controle ligado sem dono ou, no online, todas.
func _calls() -> int:
	if Online.on():
		return Squad.SIZE
	var spare: int = 0
	for device: int in Input.get_connected_joypads():
		if Party.by_device(device) == null and device != Party.main_pad:
			spare += 1
	return spare


## No online, quem hospeda mostra o código da sala no lugar do START.
func _call_text() -> String:
	if not Online.on():
		return CALL
	var code: String = Online.live.internet_code
	return code if code else Online.live.home_code()


## A IA fica com os números que sobram, e cada um só muda de vaga quando alguém o toma.
func _count_crew() -> void:
	var used: Array[int] = []
	for slot: int in table.at:
		used.append(number_at(slot))
	var kept: Dictionary[int, int] = {}
	for i: int in Squad.SIZE:
		if not table.at.has(i) and _crew.has(i) and _crew[i] not in used:
			kept[i] = _crew[i]
			used.append(_crew[i])
	for i: int in Squad.SIZE:
		if table.at.has(i) or kept.has(i):
			continue
		for number: int in range(1, Squad.SIZE + 1):
			if number not in used:
				kept[i] = number
				used.append(number)
				break
	_crew = kept


func _file_of(number: int) -> RecruitFile:
	if not _files.has(number):
		_files[number] = RecruitFile.of(number, _run)
	return _files[number]


func _on_tapped(slot: int) -> void:
	if not _is_listening() or slot != Online.my_slot():
		return
	if table.is_ready(slot):
		back(slot)
	else:
		confirm(slot)


func _on_turned(way: int, slot: int) -> void:
	if _is_listening() and slot == Online.my_slot():
		step(slot, way)


func _build() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = MenuStyle.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)
	var art: TextureRect = TextureRect.new()
	art.texture = ART
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var night: ShaderMaterial = ShaderMaterial.new()
	night.shader = BACKDROP
	art.material = night
	_root.add_child(art)
	(_heading.material as ShaderMaterial).set_shader_parameter("wear", 1.0)
	_root.add_child(_heading)
	_write_line(_team, "EQUIPE %s" % agent.tag.right(1), 28, MenuStyle.INK)
	_write_line(_money, "$ %d" % agent.wallet.money, 17, MenuStyle.DIM)
	for i: int in Squad.SIZE:
		var slot: SelectSlot = SelectSlot.new().setup(i)
		slot.turned.connect(_on_turned.bind(i))
		slot.tapped.connect(_on_tapped.bind(i))
		_root.add_child(slot)
		_slots.append(slot)
	_exit.visible = Online.my_slot() == 0
	_exit.pressed.connect(_on_exit)
	_root.add_child(_exit)
	_count.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_count.draw.connect(_draw_count)
	_root.add_child(_count)


func _on_exit() -> void:
	if _is_listening():
		back(Online.my_slot())


func _write_line(line: Label, text: String, font_size: int, color: Color) -> void:
	line.text = text
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", color)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_root.add_child(line)


## Em tela larga as vagas alargam; em tela alta, crescem para baixo.
func _lay() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size / U
	var wide: float = minf((view.x - EDGE * 2.0 - GAP * 4.0) / Squad.SIZE, WIDEST)
	var room: float = view.y - HEAD - FOOT
	var tall: float = minf(room, TALLEST)
	var top: float = HEAD + (room - tall) * 0.5
	var left: float = (view.x - wide * Squad.SIZE - GAP * 4.0) * 0.5
	for i: int in _slots.size():
		_slots[i].position = Vector2(left + i * (wide + GAP), top) * U
		_slots[i].size = Vector2(wide, tall) * U
	var head: float = (top - HEAD) * U
	_heading.position = Vector2(left + 3.0, 0.0) * U + Vector2(0.0, head + 8.0)
	var right: float = (view.x - left - 4.0) * U
	_team.size = Vector2(300.0, 34.0)
	_team.position = Vector2(right - 300.0, head + 20.5)
	_money.size = Vector2(300.0, 24.0)
	_money.position = Vector2(right - 300.0, head + 55.0)
	var base: float = (top + tall + 20.0) * U
	_exit.size = Vector2(_exit.natural_width() + 10.0, LINE * 0.75)
	_exit.position = Vector2((left + 4.0) * U - 14.0, base - 3.0)
	_count.size = Vector2(300.0, 30.0)
	_count.position = Vector2(right - 300.0, base)


## As fichas caem na mesa, uma depois da outra.
func _deal() -> void:
	_root.modulate.a = 0.0
	create_tween().tween_property(_root, "modulate:a", 1.0, 0.18)
	for i: int in _slots.size():
		var home: float = _slots[i].position.y
		_slots[i].position.y = home + 46.0
		(
			create_tween()
			. tween_property(_slots[i], "position:y", home, 0.26)
			. set_delay(0.035 * i)
			. set_trans(Tween.TRANS_BACK)
			. set_ease(Tween.EASE_OUT)
		)


## Sozinho não há por quem esperar.
func _draw_count() -> void:
	if table.at.size() < 2:
		return
	var rest: String = " de %d prontos" % table.at.size()
	var done: String = str(table.ready_count())
	var from: float = _count.size.x - MenuStyle.wide(done + rest, 18)
	HudDraw.text(_count, Vector2(from, 18.0), done, 18, MenuStyle.INK)
	var after: float = from + MenuStyle.wide(done, 18)
	HudDraw.text(_count, Vector2(after, 18.0), rest, 18, MenuStyle.DIM)
