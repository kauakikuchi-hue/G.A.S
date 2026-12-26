class_name BaseDoor
extends Node3D
## Porta de duas folhas que corre para dentro da parede quando alguém chega. É só enfeite: não tem
## colisão, então nunca prende ninguém nem difere entre as máquinas.

const SPEED: float = 3.6
## Mais longe que isto, a porta que um figurante abre não se ouve.
const EARSHOT: float = 6.0

## Distância em que ela abre, e quanto cada folha corre.
@export var reach: float = 2.7
@export var slide: float = 1.24

var _open: float = 0.0

@onready var _left: Node3D = $Left
@onready var _right: Node3D = $Right
@onready var _home: float = _left.position.x


func openness() -> float:
	return _open


## `people` são os pés de quem joga; `others`, os de quem anda de folga pela base.
func watch(people: PackedVector3Array, delta: float, others: PackedVector3Array = []) -> void:
	var near: bool = _is_near(people, reach) or _is_near(others, reach)
	if near and is_zero_approx(_open) and _is_near(people, EARSHOT):
		Sfx.once(self, &"door", -22.0)
	_open = move_toward(_open, 1.0 if near else 0.0, SPEED * delta)
	var slid: float = smoothstep(0.0, 1.0, _open) * slide
	_left.position.x = _home - slid
	_right.position.x = -_home + slid


func _is_near(people: PackedVector3Array, far: float) -> bool:
	if people.is_empty():
		return false
	var here: Vector3 = global_position
	for at: Vector3 in people:
		if absf(at.x - here.x) < far and Vector2(at.x - here.x, at.z - here.z).length() < far:
			return true
	return false
