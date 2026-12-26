class_name Pilot
extends RefCounted
## O comando de um jogador. O dono da tela (lugar 0) usa as ações normais do projeto; cada
## convidado tem uma cópia delas com o nome do lugar na frente, ligada ao controle dele ou à rede.

const ACTIONS: Array[StringName] = [
	&"move_left",
	&"move_right",
	&"move_up",
	&"move_down",
	&"attack",
	&"shoot",
	&"dodge",
	&"reload",
	&"gas",
	&"ability",
	&"next_member",
	&"member_1",
	&"member_2",
	&"member_3",
	&"member_4",
	&"member_5",
	&"order_focus",
	&"order_advance",
	&"order_retreat",
	&"order_defend",
	&"new_recruit",
	&"give_up",
	&"mark",
	&"order_gas",
]
const NO_DEVICE: int = -1
const DEADZONE: float = 0.25

static var _main: Pilot

var slot: int = 0
var device: int = NO_DEVICE
## Está num painel que usa os números: eles não trocam de agente.
var busy: bool = false

## No online, o comando vem daqui, igual em todas as máquinas. Nulo = lê os botões.
var _frame: PilotFrame
var _before: int = 0
## Apertos já usados neste quadro, um bit por ação.
var _spent: int = 0
var _spent_at: int = -1


## O comando do dono da tela.
static func main() -> Pilot:
	if _main == null:
		_main = Pilot.new()
	return _main


## Um comando parado, para o corpo de quem está com as mãos ocupadas.
static func still(new_slot: int) -> Pilot:
	var pilot: Pilot = Pilot.new()
	pilot.slot = new_slot
	pilot.feed(PilotFrame.new())
	return pilot


## Convidado neste controle, na mesma tela.
static func gamepad(new_slot: int, new_device: int) -> Pilot:
	var pilot: Pilot = remote(new_slot)
	pilot.device = new_device
	for base: StringName in ACTIONS:
		for event: InputEvent in InputMap.action_get_events(base):
			if event is InputEventJoypadButton or event is InputEventJoypadMotion:
				var own: InputEvent = event.duplicate()
				own.device = new_device
				if not InputMap.action_has_event(pilot.action(base), own):
					InputMap.action_add_event(pilot.action(base), own)
	return pilot


## Convidado sem controle nesta máquina: quem aperta as ações é a rede.
static func remote(new_slot: int) -> Pilot:
	var pilot: Pilot = Pilot.new()
	pilot.slot = new_slot
	for base: StringName in ACTIONS:
		var own: StringName = pilot.action(base)
		if InputMap.has_action(own):
			InputMap.action_erase_events(own)
		else:
			InputMap.add_action(own, DEADZONE)
	return pilot


## O que está apertado nesta máquina, um bit por ação.
static func read_local() -> int:
	var bits: int = 0
	for i: int in ACTIONS.size():
		if Input.is_action_pressed(ACTIONS[i]) or Input.is_action_just_pressed(ACTIONS[i]):
			bits |= 1 << i
	return bits


## Entrega o comando deste quadro. Nulo volta a ler os botões.
func feed(frame: PilotFrame) -> void:
	_before = _frame.bits if _frame else 0
	_frame = frame


func is_fed() -> bool:
	return _frame != null


## Ponto do chão que o cursor aponta, ou nulo se este jogador não usa o cursor.
func aim_point() -> Variant:
	return _frame.aim if _frame and _frame.pointer else null


func is_guest() -> bool:
	return slot > 0


func action(base: StringName) -> StringName:
	return base if slot == 0 else StringName("p%d_%s" % [slot + 1, base])


func pressed(base: StringName) -> bool:
	if _frame:
		return _frame.bits & _bit(base) != 0
	return Input.is_action_pressed(action(base))


func just_pressed(base: StringName) -> bool:
	if _spent & _bit(base) and _spent_at == SimClock.now():
		return false
	if _frame:
		return _frame.bits & ~_before & _bit(base) != 0
	return Input.is_action_just_pressed(action(base))


## Este aperto já serviu para alguma coisa: no resto do quadro ninguém mais o vê.
func spend(base: StringName) -> void:
	_spent = _bit(base) | (_spent if _spent_at == SimClock.now() else 0)
	_spent_at = SimClock.now()


func move() -> Vector2:
	if _frame:
		return _frame.move
	return Input.get_vector(
		action(&"move_left"), action(&"move_right"), action(&"move_up"), action(&"move_down")
	)


func _bit(base: StringName) -> int:
	return 1 << ACTIONS.find(base)


## O convidado saiu: as ações dele somem.
func forget() -> void:
	if not is_guest():
		return
	for base: StringName in ACTIONS:
		if InputMap.has_action(action(base)):
			InputMap.erase_action(action(base))
