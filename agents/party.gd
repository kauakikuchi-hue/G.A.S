class_name Party
extends RefCounted
## Quem joga junto nesta máquina. Continua igual de um mapa para o outro.

const MAX_GUESTS: int = 4

static var guests: Array[Pilot] = []
## O número que cada lugar escolheu na seleção (lugar -> número). Vale na base e na missão.
static var wishes: Dictionary[int, int] = {}
## Quem entrou com o jogo andando e ainda escolhe o número: até lá, não tem agente.
static var choosing: Array[Pilot] = []
## Controle do dono da tela: o último em que ele apertou algo. O START dele abre o menu.
static var main_pad: int = Pilot.NO_DEVICE
## Eventos de controle do dono da tela, como o projeto os define.
static var _shared: Dictionary[StringName, Array] = {}


## Entra pelo controle. Nulo se ele já joga ou não cabe mais ninguém.
static func join(device: int) -> Pilot:
	if Online.on() or guests.size() >= MAX_GUESTS or by_device(device) != null:
		return null
	_remember_shared()
	var pilot: Pilot = Pilot.gamepad(_free_slot(), device)
	guests.append(pilot)
	if main_pad == device:
		main_pad = Pilot.NO_DEVICE
	_split_pads()
	return pilot


## Entra pela rede, no lugar que o host deu.
static func join_remote(slot: int) -> Pilot:
	var pilot: Pilot = Pilot.remote(slot)
	pilot.feed(PilotFrame.new())
	guests.append(pilot)
	return pilot


static func is_main_pad(device: int) -> bool:
	return by_device(device) == null and (main_pad == device or Online.on())


## Aprende com qual controle o dono da tela joga. START sozinho não conta: é de quem chega.
static func notice(event: InputEvent) -> void:
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	var stick: InputEventJoypadMotion = event as InputEventJoypadMotion
	if button and button.pressed and button.button_index != JOY_BUTTON_START:
		if by_device(button.device) == null:
			main_pad = button.device
	elif stick and absf(stick.axis_value) > 0.5 and by_device(stick.device) == null:
		main_pad = stick.device


static func leave(pilot: Pilot) -> void:
	guests.erase(pilot)
	choosing.erase(pilot)
	wishes.erase(pilot.slot)
	pilot.forget()
	_split_pads()


static func clear() -> void:
	for pilot: Pilot in guests.duplicate():
		leave(pilot)
	wishes.clear()


## As escolhas que vieram do host. Só o que existe no jogo, e só de quem está aqui.
static func read_wishes(raw: Variant) -> void:
	wishes.clear()
	var sent: Dictionary = raw if raw is Dictionary else {}
	for pilot: Pilot in guests:
		var number: Variant = sent.get(pilot.slot)
		if number is int and number >= 1 and number <= Squad.SIZE:
			wishes[pilot.slot] = number


## O número deste convidado entre os que sobram: o que ele escolheu ou, se já foi, o primeiro
## que ninguém pediu. `taken` são os que já têm dono.
static func number_for(pilot: Pilot, taken: Array[int]) -> int:
	var wish: int = wishes.get(pilot.slot, 0)
	if wish > 0 and wish not in taken:
		return wish
	var second: int = 0
	for number: int in range(1, Squad.SIZE + 1):
		if number in taken:
			continue
		if not _is_wanted(number, pilot):
			return number
		if second == 0:
			second = number
	return maxi(second, 1)


static func by_device(device: int) -> Pilot:
	for pilot: Pilot in guests:
		if pilot.device == device and device != Pilot.NO_DEVICE:
			return pilot
	return null


## Se outro convidado escolheu este número.
static func _is_wanted(number: int, but: Pilot) -> bool:
	return guests.any(func(p: Pilot) -> bool: return p != but and wishes.get(p.slot, 0) == number)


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
