class_name Party
extends RefCounted
## Quem joga junto nesta máquina. Continua igual de um mapa para o outro.

const MAX_GUESTS: int = 4

static var guests: Array[Pilot] = []
## Eventos de controle do dono da tela, como o projeto os define.
static var _shared: Dictionary[StringName, Array] = {}


## Entra pelo controle. Nulo se ele já joga ou não cabe mais ninguém.
static func join(device: int) -> Pilot:
	if Online.on() or guests.size() >= MAX_GUESTS or by_device(device) != null:
		return null
	_remember_shared()
	var pilot: Pilot = Pilot.gamepad(_free_slot(), device)
	guests.append(pilot)
	_split_pads()
	return pilot


## Entra pela rede, no lugar que o host deu.
static func join_remote(slot: int) -> Pilot:
	var pilot: Pilot = Pilot.remote(slot)
	pilot.feed(PilotFrame.new())
	guests.append(pilot)
	return pilot


static func leave(pilot: Pilot) -> void:
	guests.erase(pilot)
	pilot.forget()
	_split_pads()


static func clear() -> void:
	for pilot: Pilot in guests.duplicate():
		leave(pilot)


static func by_device(device: int) -> Pilot:
	for pilot: Pilot in guests:
		if pilot.device == device and device != Pilot.NO_DEVICE:
			return pilot
	return null


static func _free_slot() -> int:
	for slot: int in range(1, MAX_GUESTS + 1):
		if not guests.any(func(p: Pilot) -> bool: return p.slot == slot):
			return slot
	return MAX_GUESTS


static func _remember_shared() -> void:
	if not _shared.is_empty():
		return
	for base: StringName in Pilot.ACTIONS:
		_shared[base] = InputMap.action_get_events(base).filter(_is_pad)


static func _is_pad(event: InputEvent) -> bool:
	return event is InputEventJoypadButton or event is InputEventJoypadMotion


## O controle de um convidado deixa de mexer no agente do dono da tela.
static func _split_pads() -> void:
	var taken: Array[int] = []
	for pilot: Pilot in guests:
		if pilot.device != Pilot.NO_DEVICE:
			taken.append(pilot.device)
	for base: StringName in _shared:
		for event: InputEvent in InputMap.action_get_events(base).filter(_is_pad):
			InputMap.action_erase_event(base, event)
		for event: InputEvent in _shared[base]:
			if taken.is_empty():
				InputMap.action_add_event(base, event)
				continue
			for device: int in Input.get_connected_joypads():
				if device in taken:
					continue
				var own: InputEvent = event.duplicate()
				own.device = device
				InputMap.action_add_event(base, own)
