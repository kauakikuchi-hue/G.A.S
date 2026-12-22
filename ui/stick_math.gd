class_name StickMath
extends RefCounted
## Contas do stick virtual, sem nada visual.

const ACTIONS: Array[String] = ["move_left", "move_right", "move_up", "move_down"]


## Vetor do stick (comprimento 0 a 1) a partir de onde o dedo encostou e onde está agora.
## Abaixo da zona morta vale zero; o resto é reescalado para começar em zero.
static func vector_from_drag(
	origin: Vector2, point: Vector2, radius: float, deadzone: float
) -> Vector2:
	var raw: Vector2 = (point - origin) / maxf(radius, 0.001)
	var length: float = minf(raw.length(), 1.0)
	if length <= deadzone:
		return Vector2.ZERO
	var scaled: float = (length - deadzone) / (1.0 - deadzone)
	return raw.normalized() * scaled


## Força de cada ação de movimento para um vetor do stick (y positivo = para baixo na tela).
static func action_strengths(v: Vector2) -> Dictionary:
	return {
		"move_left": maxf(-v.x, 0.0),
		"move_right": maxf(v.x, 0.0),
		"move_up": maxf(-v.y, 0.0),
		"move_down": maxf(v.y, 0.0),
	}
