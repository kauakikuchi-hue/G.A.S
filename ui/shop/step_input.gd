class_name StepInput
extends RefCounted
## Um passo por toque nas setas, no WASD, no direcional ou no analógico; segurando, repete.

const WAIT: float = 0.34
const EVERY: float = 0.11
## O analógico só conta depois da metade: a folga dele não anda na tela.
const FIRM: float = 0.5
const WAYS: Dictionary[Vector2i, Array] = {
	Vector2i.LEFT: [&"ui_left", &"move_left"],
	Vector2i.RIGHT: [&"ui_right", &"move_right"],
	Vector2i.UP: [&"ui_up", &"move_up"],
	Vector2i.DOWN: [&"ui_down", &"move_down"],
}

## De quem são as setas; nulo = quem estiver na frente da tela.
var pilot: Pilot

var _held: Vector2i = Vector2i.ZERO
var _left: float = 0.0
## A direção que já vinha apertada quando a tela abriu não vale.
var _stale: bool = true


## O passo deste quadro; zero se não há.
func read(delta: float) -> Vector2i:
	var way: Vector2i = _way()
	if _stale:
		_stale = way != Vector2i.ZERO
		return Vector2i.ZERO
	if way != _held:
		_held = way
		_left = WAIT
		return way
	_left -= delta
	if way == Vector2i.ZERO or _left > 0.0:
		return Vector2i.ZERO
	_left = EVERY
	return way


## A direção mais forte agora.
func _way() -> Vector2i:
	var best: Vector2i = Vector2i.ZERO
	var most: float = FIRM
	for way: Vector2i in WAYS:
		for action: StringName in _actions(way):
			var strength: float = Input.get_action_strength(action)
			if strength > most:
				best = way
				most = strength
	return best


## Com convidado na mesma tela, o direcional de um não anda na escolha do outro.
func _actions(way: Vector2i) -> Array:
	if pilot == null or (not pilot.is_guest() and Party.guests.is_empty()) or Online.on():
		return WAYS[way]
	return [pilot.action(WAYS[way][1])]
