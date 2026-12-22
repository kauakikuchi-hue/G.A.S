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
]
const NO_DEVICE: int = -1
const DEADZONE: float = 0.25

static var _main: Pilot

var slot: int = 0
var device: int = NO_DEVICE


## O comando do dono da tela.
static func main() -> Pilot:
	if _main == null:
		_main = Pilot.new()
	return _main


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


func is_guest() -> bool:
	return slot > 0


func action(base: StringName) -> StringName:
	return base if slot == 0 else StringName("p%d_%s" % [slot + 1, base])


func pressed(base: StringName) -> bool:
	return Input.is_action_pressed(action(base))


func just_pressed(base: StringName) -> bool:
	return Input.is_action_just_pressed(action(base))


func move() -> Vector2:
	return Input.get_vector(
		action(&"move_left"), action(&"move_right"), action(&"move_up"), action(&"move_down")
	)


## O convidado saiu: as ações dele somem.
func forget() -> void:
	if not is_guest():
		return
	for base: StringName in ACTIONS:
		if InputMap.has_action(action(base)):
			InputMap.erase_action(action(base))
