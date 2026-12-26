class_name BaseRoom
extends Node3D
## Uma sala da base. A colisão (`Solid`) e os objetos de usar (`Spots`) ficam sempre ligados, iguais
## em todas as máquinas; só o enfeite (`Look`) apaga quando a sala sai da tela de quem joga aqui.

## Do chão ao alto da placa mais alta: até aqui a sala pode aparecer na tela.
const TALLEST: float = 3.4
## Folga além do chão: as paredes.
const EDGE: float = 0.6

## Largura e fundo do chão, em metros, a partir do canto de trás.
@export var size: Vector2 = Vector2(10.0, 8.0)
## Som do passo nesta sala, dos nomes de `AgentSteps.set_ground`.
@export var ground: StringName = &"step"

@onready var _look: Node3D = $Look


func area() -> Rect2:
	return Rect2(Vector2(global_position.x, global_position.z), size)


## Se o ponto está no chão da sala, ou até `beyond` metros além dele.
func holds(point: Vector3, beyond: float = 0.0) -> bool:
	return area().grow(beyond).has_point(Vector2(point.x, point.z))


## A caixa que a sala ocupa, para saber se está na tela.
func bounds() -> AABB:
	var out: Vector3 = Vector3(EDGE, 0.0, EDGE)
	return AABB(global_position - out, Vector3(size.x, TALLEST, size.y) + out * 2.0)


func is_seen() -> bool:
	return _look.visible


func set_seen(seen: bool) -> void:
	if seen == _look.visible:
		return
	_look.visible = seen
	_look.process_mode = Node.PROCESS_MODE_INHERIT if seen else Node.PROCESS_MODE_DISABLED
