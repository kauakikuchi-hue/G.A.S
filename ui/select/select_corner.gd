class_name SelectCorner
extends CanvasLayer
## Quem aperta START com o jogo andando escolhe o número numa vaga só, no canto, sem parar os
## outros. Até carimbar, a IA continua com a equipe.

const EDGE: float = 16.0
## Acima da faixa da equipe, para não tapar a vida de ninguém.
const RISE: float = 84.0
const GAP: float = 10.0
const SIZE: Vector2 = Vector2(180.0, 322.0)
## O tempo de ver o carimbo antes de assumir.
const STAMP_FRAMES: int = 26

var pilot: Pilot
var number: int = 1

var _letter: String = ""
var _run: Dictionary = {}
var _files: Dictionary[int, RecruitFile] = {}
## Recebe um número e diz se dá para ficar com ele agora.
var _is_open: Callable
var _way: int = 1
var _done_left: int = 0
var _steps: StepInput = StepInput.new()
var _slot: SelectSlot = SelectSlot.new()


static func call_in(on: Node, new_pilot: Pilot, host: AgentCube, is_open: Callable) -> SelectCorner:
	var corner: SelectCorner = SelectCorner.new()
	corner.pilot = new_pilot
	Session.store(host)
	corner._run = Session.export_run()
	corner._letter = host.tag.right(1)
	corner._is_open = is_open
	on.add_child(corner)
	return corner


func _ready() -> void:
	name = "Corner%d" % pilot.slot
	layer = 9
	add_to_group(ShopScreen.HUD)
	Party.choosing.append(pilot)
	_steps.pilot = pilot
	for wanted: int in range(Squad.SIZE, 0, -1):
		if _is_open.call(wanted):
			number = wanted
	_slot.is_short = true
	_slot.size = SIZE
	add_child(_slot.setup(pilot.slot))
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_refresh()
	Sfx.once(self, &"ui_ok", -8.0)


func _exit_tree() -> void:
	Party.choosing.erase(pilot)


func _physics_process(delta: float) -> void:
	if pilot not in Party.guests:
		queue_free()
		return
	if _done_left > 0:
		_done_left -= 1
		if _done_left == 0:
			Party.wishes[pilot.slot] = number
			Party.choosing.erase(pilot)
			queue_free()
		return
	var turn: Vector2i = _steps.read(delta)
	if turn.y != 0:
		step(turn.y)
	_refresh()


func _input(event: InputEvent) -> void:
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button == null or not button.pressed or button.device != pilot.device or _done_left > 0:
		return
	match button.button_index:
		JOY_BUTTON_A:
			confirm()
		JOY_BUTTON_B:
			Sfx.once(get_parent(), &"ui_back", -8.0)
			Party.leave(pilot)
		JOY_BUTTON_DPAD_UP:
			step(-1)
		JOY_BUTTON_DPAD_DOWN:
			step(1)
		_:
			return
	get_viewport().set_input_as_handled()


func step(way: int) -> void:
	_way = way
	number = SelectTable.beside(number, way)
	_slot.nudge(way)
	Sfx.once(self, &"ui_move", -12.0)
	_refresh()


func confirm() -> void:
	if _done_left > 0:
		return
	if not _is_open.call(number):
		_slot.refuse()
		Sfx.once(self, &"code_bad", -10.0)
		return
	_done_left = STAMP_FRAMES
	Sfx.once(self, &"slam", -9.0)
	_refresh()


func _refresh() -> void:
	var view: Vector2 = get_viewport().get_visible_rect().size
	var place: int = maxi(Party.choosing.find(pilot), 0)
	var left: float = view.x - EDGE - SIZE.x - place * (SIZE.x + GAP)
	_slot.position = Vector2(left, view.y - RISE - SIZE.y)
	var color: Color = SelectScreen.MARKERS.guest_colors[pilot.slot - 1]
	var taken: bool = _done_left == 0 and not _is_open.call(number)
	if not _files.has(number):
		_files[number] = RecruitFile.of(number, _run)
	_slot.person(
		"J%d" % (pilot.slot + 1), color, _files[number], _letter, _done_left > 0, taken, _way
	)
