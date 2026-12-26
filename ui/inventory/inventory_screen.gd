class_name InventoryScreen
extends CanvasLayer
## O inventário: a bancada na tela toda, só para ver. Nada daqui muda a partida, então nada viaja
## pela rede. Sozinho ou na mesma tela o jogo para; no online ele segue e o agente fica parado,
## como no menu.

const ACTION: StringName = &"inventory"
## O tempo de soltar a tecla que fechou, para ela não virar golpe nem esquiva.
const LEAVE_FRAMES: int = 10
const EDGE: float = 14.0
const HAZE: Shader = preload("res://ui/inventory/haze.gdshader")
const DPAD: Dictionary[JoyButton, Vector2i] = {
	JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT,
	JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT,
	JOY_BUTTON_DPAD_UP: Vector2i.UP,
	JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN,
}

## Com ele aberto no online, os botões não chegam ao agente.
static var is_open: bool = false

var squad: Squad
## Quem abriu: só o controle dele anda aqui.
var pilot: Pilot

var _table: KitTable = KitTable.new()
var _first: AgentCube
var _steps: StepInput = StepInput.new()
var _stopped: bool = false
var _leaving: int = 0
var _hud: Array[CanvasLayer] = []


## Abre em cima de `on`, no agente de quem pediu. Nulo se outra tela já está na frente ou se este
## jogador não tem agente agora.
static func open(on: Node, team: Squad = null, chooser: Pilot = null) -> InventoryScreen:
	var who: Pilot = chooser if chooser else mine()
	var agent: AgentCube = agent_of(on.get_tree(), team, who)
	if (
		not can_open(on.get_tree(), team)
		or agent == null
		or agent.process_mode == PROCESS_MODE_DISABLED
	):
		return null
	var screen: InventoryScreen = InventoryScreen.new()
	screen.squad = team
	screen.pilot = who
	screen._first = agent
	on.add_child(screen)
	return screen


## Só com o jogo à vista: nem loja, ficha ou menu na frente, nem a equipe toda no chão.
static func can_open(tree: SceneTree, team: Squad = null) -> bool:
	if is_open or GameMenu.is_open or ShopScreen.is_open or tree.paused:
		return false
	return team == null or not team.standing().is_empty()


## O jogador desta máquina.
static func mine() -> Pilot:
	for guest: Pilot in Party.guests:
		if Online.on() and guest.slot == Online.my_slot():
			return guest
	return Pilot.main()


## O agente que este jogador comanda, na missão ou na base; nulo se ele está sem nenhum.
static func agent_of(tree: SceneTree, team: Squad, who: Pilot) -> AgentCube:
	if team:
		return team.party.agent_of(who) if who.is_guest() else team.player
	for body: AgentCube in _people(tree):
		if body.pilot == who:
			return body
	return null


## Clique do botão esquerdo em cima deste cartão.
static func is_click(event: InputEvent, card: Control) -> bool:
	var click: InputEventMouseButton = event as InputEventMouseButton
	if click == null or not click.pressed or click.button_index != MOUSE_BUTTON_LEFT:
		return false
	return card.is_visible_in_tree() and card.get_global_rect().has_point(click.position)


## Os agentes de gente que andam por este mapa.
static func _people(tree: SceneTree) -> Array[AgentCube]:
	var found: Array[AgentCube] = []
	for node: Node in tree.get_nodes_in_group(ShopFront.CROWD):
		var body: AgentCube = node as AgentCube
		if body and body.is_player and not body.is_queued_for_deletion():
			found.append(body)
	return found


func _ready() -> void:
	name = "Inventory"
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	is_open = true
	_steps.pilot = pilot
	if not Online.on() and not get_tree().paused:
		_stopped = true
		get_tree().paused = true
	_hide_hud()
	_build()
	get_viewport().size_changed.connect(_fit)
	get_tree().node_added.connect(_on_node_added)
	_fit()
	Sfx.once(self, &"ui_ok", -8.0)


func _exit_tree() -> void:
	_let_go()


func _physics_process(_delta: float) -> void:
	if _leaving > 0:
		_leaving -= 1
		if _leaving == 0:
			_let_go()
			queue_free()


func _process(delta: float) -> void:
	if _leaving > 0:
		return
	if not is_instance_valid(_table.agent) or (squad and squad.standing().is_empty()):
		close()
		return
	# Alguém entrou na sala com a tela aberta: a partida online não espera por ninguém.
	if _stopped and Online.on():
		_stopped = false
		get_tree().paused = false
	var turn: Vector2i = _steps.read(delta)
	if turn != Vector2i.ZERO:
		walk(turn)


func _input(event: InputEvent) -> void:
	KeyBinds.notice(event)
	if _leaving > 0 or (event is InputEventJoypadButton and not _is_his(event)):
		return
	var used: bool = _point(event)
	if event.is_pressed() and not event.is_echo() and not used:
		used = _press(event)
	if used:
		get_viewport().set_input_as_handled()


## Um passo pelos itens.
func walk(turn: Vector2i) -> void:
	if _table.walk(turn):
		Sfx.once(self, &"ui_move", -12.0)


## Olha o vizinho na fila dos números. Não troca quem se comanda.
func turn_member(way: int) -> void:
	var list: Array[AgentCube] = _table.members
	var at: int = list.find(_table.agent)
	look_at_member(list[posmod(at + way, list.size())])


func look_at_member(agent: AgentCube) -> void:
	if agent == null or agent == _table.agent or not is_instance_valid(agent):
		return
	_table.show_agent(agent)
	Sfx.once(self, &"ui_move", -12.0)


## Some na hora; o jogo só volta depois de a tecla ser solta.
func close() -> void:
	if _leaving > 0:
		return
	_leaving = LEAVE_FRAMES
	visible = false
	_show_hud()
	Sfx.once(get_parent(), &"ui_back", -8.0)


func table() -> KitTable:
	return _table


func _build() -> void:
	var haze: ColorRect = ColorRect.new()
	haze.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = HAZE
	haze.material = mat
	add_child(haze)
	_table.squad = squad
	_table.members = squad.members.duplicate() if squad else _people(get_tree())
	_table.members.sort_custom(
		func(a: AgentCube, b: AgentCube) -> bool: return a.number() < b.number()
	)
	_table.place = _place_name()
	add_child(_table)
	_table.show_agent(_first)


func _place_name() -> String:
	if squad == null:
		return "BASE"
	for node: Node in get_tree().get_nodes_in_group(ShopScreen.HUD):
		if node is CombatHud:
			return (node.get_node("Place") as Label).text
	return ""


## A bancada no meio da tela, do tamanho do desenho; só encolhe se a janela for menor que ele.
func _fit() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var rubber: Rect2 = Rect2(
		KitTable.PANEL.position * KitTable.PART, KitTable.PANEL.size * KitTable.PART
	)
	var room: Vector2 = view - Vector2.ONE * EDGE * 2.0
	var part: float = minf(1.0, minf(room.x / rubber.size.x, room.y / rubber.size.y))
	_table.scale = Vector2.ONE * part
	_table.position = ((view - _table.size * part) * 0.5).round()
	_table.fit(part * get_viewport().get_screen_transform().get_scale().x)


## Botões do teclado e do controle. Verdadeiro se serviu.
func _press(event: InputEvent) -> bool:
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var key: InputEventKey = event as InputEventKey
	var pad: JoyButton = button.button_index if button else JOY_BUTTON_INVALID
	var code: Key = key.physical_keycode if key else KEY_NONE
	var number: int = code - KEY_0
	if (
		event.is_action(ACTION)
		or pad in [JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_BACK]
		or code == KEY_ESCAPE
	):
		close()
	elif pad == JOY_BUTTON_LEFT_SHOULDER or code == KEY_Q:
		turn_member(-1)
	elif pad == JOY_BUTTON_RIGHT_SHOULDER or code == KEY_E:
		turn_member(1)
	elif number >= 1 and number <= Squad.SIZE:
		for agent: AgentCube in _table.members:
			if is_instance_valid(agent) and agent.number() == number:
				look_at_member(agent)
	elif DPAD.has(pad) and _is_shared():
		walk(DPAD[pad])
	else:
		return false
	return true


## Com mais gente na tela, as setas do projeto não separam os controles: o direcional entra aqui.
func _is_shared() -> bool:
	return not Online.on() and (pilot.is_guest() or not Party.guests.is_empty())


## Mouse e dedo: passar escolhe, tocar escolhe, troca de número ou fecha.
func _point(event: InputEvent) -> bool:
	var move: InputEventMouseMotion = event as InputEventMouseMotion
	if move:
		_choose_at(move.position)
		return false
	var click: InputEventMouseButton = event as InputEventMouseButton
	var touch: InputEventScreenTouch = event as InputEventScreenTouch
	if click == null and touch == null:
		return false
	var down: bool = touch.pressed if touch else click.pressed
	if not down or (click and click.button_index != MOUSE_BUTTON_LEFT):
		return true
	var at: Vector2 = touch.position if touch else click.position
	var inside: Vector2 = _inside(at)
	if _table.close_box().has_point(inside):
		close()
	elif _table.member_at(inside):
		look_at_member(_table.member_at(inside))
	else:
		_choose_at(at)
	return true


func _choose_at(point: Vector2) -> void:
	if _table.choose(_table.spot_at(_inside(point))):
		Sfx.once(self, &"ui_move", -12.0)


func _inside(point: Vector2) -> Vector2:
	return (point - _table.position) / _table.scale


func _is_his(event: InputEvent) -> bool:
	if Online.on():
		return true
	var owner_pilot: Pilot = Party.by_device(event.device)
	return owner_pilot == (pilot if pilot.is_guest() else null)


## No online uma ficha ou a loja abre sozinha, igual para todos: o inventário dá lugar a ela antes
## de ela esconder a HUD.
func _on_node_added(node: Node) -> void:
	if node is PaperScreen or node is ShopScreen or node is KillCam:
		_let_go()
		queue_free()


func _hide_hud() -> void:
	for node: Node in get_tree().get_nodes_in_group(ShopScreen.HUD):
		var piece: CanvasLayer = node as CanvasLayer
		if piece and piece.visible:
			piece.visible = false
			_hud.append(piece)


func _show_hud() -> void:
	for piece: CanvasLayer in _hud:
		if is_instance_valid(piece):
			piece.visible = true
	_hud = []


func _let_go() -> void:
	if _stopped:
		get_tree().paused = false
	_stopped = false
	is_open = false
	_show_hud()
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
