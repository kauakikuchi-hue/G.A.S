class_name AgentGesture
extends RefCounted
## O gesto de quem usa a mecânica do número, com o braço livre, por cima da animação: o 5
## estende a mão, o 3 fala no rádio e o 1 aponta. Só desenho: não prende nem atrasa ninguém.

const HEAL: StringName = &"heal"
const CALL: StringName = &"call"
const ORDER: StringName = &"order"
## Quadros de cada gesto inteiro.
const FRAMES: Dictionary[StringName, int] = {HEAL: 40, CALL: 66, ORDER: 44}
const RISE: float = 8.0
const FALL: float = 12.0
## Para onde o braço e o antebraço apontam, no começo e no fim. Frente é +Z, esquerda é +X.
const ARMS: Dictionary[StringName, Array] = {
	HEAL:
	[Vector3(0.5, 0.7, 0.3), Vector3(0.1, 1.0, 0.4), Vector3(0.1, 0.05, 1.0), Vector3(0, 0.15, 1)],
	CALL:
	[
		Vector3(0.9, -0.1, 0.4),
		Vector3(-0.3, 1.0, 0.1),
		Vector3(0.9, 0.0, 0.4),
		Vector3(-0.35, 1, 0.1)
	],
	ORDER:
	[
		Vector3(0.3, 1.0, 0.0),
		Vector3(0.1, 1.0, 0.1),
		Vector3(0.1, 0.1, 1.0),
		Vector3(0.0, 0.1, 1.0)
	],
}
const UPPER: String = "L_Upperarm"
const LOWER: String = "L_Forearm"
const HAND: String = "L_Hand"
const HEAD: String = "Head"
const HEAD_TILT: float = 0.22

var _kind: StringName = &""
var _age: int = 0
var _weight: float = 0.0


func start(kind: StringName) -> void:
	_kind = kind
	_age = 0


func current() -> StringName:
	return _kind


## Um quadro. `free` = o braço não está ocupado com golpe, esquiva, recarga nem mira.
func step(free: bool) -> void:
	if _kind.is_empty():
		return
	_age += 1
	var ending: bool = not free or _age > FRAMES[_kind] - int(FALL)
	_weight = move_toward(_weight, 0.0 if ending else 1.0, 1.0 / (FALL if ending else RISE))
	if ending and _weight <= 0.0:
		_kind = &""


## Dobra o braço esquerdo depois que a animação do quadro já foi aplicada.
func pose(skeleton: Skeleton3D) -> void:
	if _kind.is_empty() or _weight <= 0.0:
		return
	var arms: Array = ARMS[_kind]
	var turn: float = smoothstep(RISE, RISE + 9.0, _age)
	var weight: float = smoothstep(0.0, 1.0, _weight)
	BoneTurn.point(skeleton, UPPER, LOWER, (arms[0] as Vector3).slerp(arms[2], turn), weight)
	BoneTurn.point(skeleton, LOWER, HAND, (arms[1] as Vector3).slerp(arms[3], turn), weight)
	if _kind == CALL:
		BoneTurn.turn(skeleton, HEAD, Quaternion(Vector3.BACK, -HEAD_TILT * _weight))
