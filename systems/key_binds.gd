class_name KeyBinds
extends RefCounted
## As teclas e os botões do mouse que o jogador trocou. O controle fica como está.

const PATH: String = "user://keys.cfg"
const SECTION: String = "teclas"
## Ações que dá para trocar, com o nome que aparece no menu.
const NAMES: Dictionary[StringName, String] = {
	&"move_up": "Andar para cima",
	&"move_down": "Andar para baixo",
	&"move_left": "Andar para a esquerda",
	&"move_right": "Andar para a direita",
	&"attack": "Golpe",
	&"shoot": "Tiro",
	&"dodge": "Esquiva",
	&"reload": "Recarregar",
	&"gas": "Gás",
	&"ability": "Usar / mecânica do número",
	&"mark": "Marcar",
	&"next_member": "Próximo agente",
	&"order_focus": "Ordem: focar",
	&"order_advance": "Ordem: avançar",
	&"order_retreat": "Ordem: recuar",
	&"order_defend": "Ordem: defender",
	&"order_gas": "Ordem: inalar",
	&"inventory": "Inventário",
}
const MOUSE_NAMES: Dictionary[MouseButton, String] = {
	MOUSE_BUTTON_LEFT: "Mouse esq.",
	MOUSE_BUTTON_RIGHT: "Mouse dir.",
	MOUSE_BUTTON_MIDDLE: "Mouse meio",
	MOUSE_BUTTON_XBUTTON1: "Mouse 4",
	MOUSE_BUTTON_XBUTTON2: "Mouse 5",
}
## O Godot só sabe estes nomes em inglês.
const KEY_NAMES: Dictionary[Key, String] = {
	KEY_UP: "seta cima",
	KEY_DOWN: "seta baixo",
	KEY_LEFT: "seta esq.",
	KEY_RIGHT: "seta dir.",
	KEY_SPACE: "Espaço",
}
## Desenho dos botões do controle, pela posição.
const PAD_NAMES: Dictionary[JoyButton, String] = {
	JOY_BUTTON_A: "A",
	JOY_BUTTON_B: "B",
	JOY_BUTTON_X: "X",
	JOY_BUTTON_Y: "Y",
	JOY_BUTTON_LEFT_SHOULDER: "LB",
	JOY_BUTTON_RIGHT_SHOULDER: "RB",
}
## Quem já tem dono fixo: o menu e a troca direta de agente.
const TAKEN: Array[Key] = [KEY_ESCAPE, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5]

## Os testes trocam o caminho para não mexer nas teclas de verdade.
static var path: String = PATH
## O último comando veio do controle, ou do dedo.
static var on_pad: bool = false
static var on_touch: bool = OS.has_feature("mobile")


## Com o que o jogador mexeu por último, para os avisos mostrarem o botão certo.
static func notice(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		on_touch = true
		on_pad = false
	elif event is InputEventJoypadButton:
		if Party.by_device(event.device) == null:
			on_pad = true
			on_touch = false
	elif event is InputEventKey or event is InputEventMouseButton:
		on_pad = false
		on_touch = event.device == InputEvent.DEVICE_ID_EMULATION


static func is_bindable(event: InputEvent) -> bool:
	if event is InputEventKey:
		var code: Key = (event as InputEventKey).physical_keycode
		return code != KEY_NONE and code not in TAKEN
	return event is InputEventMouseButton and MOUSE_NAMES.has(_button(event))


## As teclas da ação, sem o controle.
static func events(action: StringName) -> Array[InputEvent]:
	return InputMap.action_get_events(action).filter(_is_desk)


static func text(action: StringName) -> String:
	var names: PackedStringArray = []
	for event: InputEvent in events(action):
		names.append(_name(event))
	return " / ".join(names) if names else "nenhuma"


## Um nome só, para caber em cima de um corpo: o botão do controle ou a tecla em uso.
static func short(action: StringName, pad: bool = on_pad) -> String:
	if pad:
		for event: InputEvent in InputMap.action_get_events(action):
			var button: InputEventJoypadButton = event as InputEventJoypadButton
			if button:
				return PAD_NAMES.get(button.button_index, "")
	var list: Array[InputEvent] = events(action)
	for event: InputEvent in list:
		if event is InputEventMouseButton:
			return _name(event)
	return _name(list[0]) if list else ""


## Troca a tecla da ação. Se ela era de outra ação, a outra fica com as antigas desta.
static func bind(action: StringName, pressed: InputEvent) -> void:
	if not is_bindable(pressed):
		return
	var fresh: InputEvent = _clean(pressed)
	var old: Array[InputEvent] = events(action)
	for other: StringName in NAMES:
		if other == action or not _has(events(other), fresh):
			continue
		var kept: Array[InputEvent] = events(other).filter(
			func(event: InputEvent) -> bool: return _code(event) != _code(fresh)
		)
		_put(other, kept if kept else old)
	_put(action, [fresh])
	_save()


static func reset() -> void:
	for action: StringName in NAMES:
		_put(action, _defaults(action))
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


## Põe as teclas guardadas. Arquivo estragado vale como nenhum.
static func apply() -> void:
	var file: ConfigFile = ConfigFile.new()
	if file.load(path) != OK:
		return
	for action: StringName in NAMES:
		var saved: Variant = file.get_value(SECTION, action, null)
		if not saved is Array:
			continue
		var found: Array[InputEvent] = []
		for code: Variant in saved:
			var event: InputEvent = _from_code(int(code)) if code is int else null
			if event and is_bindable(event):
				found.append(event)
		if found:
			_put(action, found)


static func _save() -> void:
	var file: ConfigFile = ConfigFile.new()
	for action: StringName in NAMES:
		file.set_value(SECTION, action, events(action).map(_code))
	file.save(path)


static func _put(action: StringName, list: Array[InputEvent]) -> void:
	for event: InputEvent in events(action):
		InputMap.action_erase_event(action, event)
	for event: InputEvent in list:
		InputMap.action_add_event(action, event)


static func _defaults(action: StringName) -> Array[InputEvent]:
	var found: Array[InputEvent] = []
	var setting: Dictionary = ProjectSettings.get_setting("input/" + action)
	for event: InputEvent in setting["events"]:
		if _is_desk(event):
			found.append(event)
	return found


static func _is_desk(event: InputEvent) -> bool:
	return event is InputEventKey or event is InputEventMouseButton


static func _button(event: InputEvent) -> MouseButton:
	return (event as InputEventMouseButton).button_index


static func _has(list: Array[InputEvent], wanted: InputEvent) -> bool:
	return list.any(func(event: InputEvent) -> bool: return _code(event) == _code(wanted))


## Um número por tecla: positivo é tecla, negativo é botão do mouse.
static func _code(event: InputEvent) -> int:
	if event is InputEventKey:
		return (event as InputEventKey).physical_keycode
	return -_button(event)


static func _from_code(code: int) -> InputEvent:
	if code < 0:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = -code as MouseButton
		return click
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = code as Key
	return key


## Só a tecla, sem Shift ou Ctrl juntos.
static func _clean(event: InputEvent) -> InputEvent:
	return _from_code(_code(event))


static func _name(event: InputEvent) -> String:
	if event is InputEventMouseButton:
		return MOUSE_NAMES.get(_button(event), "Mouse")
	var code: Key = (event as InputEventKey).physical_keycode
	# A letra impressa no teclado do jogador, que pode não ser QWERTY.
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return KEY_NAMES.get(code, OS.get_keycode_string(code))
