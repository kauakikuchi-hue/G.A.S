class_name EnemyPlate
extends MeshInstance3D
## A laje de aço que o Brutamontes segura: fecha a frente dele, abre como porta no golpe e
## fica no chão quando ele cai.

const MODEL: PackedScene = preload("res://enemies/models/placa.glb")
## Largura dela no modelo e a borda em que a mão pega.
const WIDTH: float = 2.16
const GRIP: Vector3 = Vector3(-0.62, 0.66, 0.12)
## Inclinação, com o topo encostado nele, e o quanto ela abre no golpe.
const LEAN: float = 0.3
const SWING: float = 1.35
const THICKNESS: float = 0.25

## Onde ela fica fechada.
var _closed: Vector3 = Vector3.ZERO


## Uma laje na largura pedida.
static func cut(width: float) -> EnemyPlate:
	var model: Node = MODEL.instantiate()
	var plate: EnemyPlate = EnemyPlate.new()
	plate.mesh = (model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	model.free()
	plate.scale = Vector3.ONE * width / WIDTH
	BodySkin.wear(plate)
	return plate


## Fecha a frente de um corpo deste tamanho.
func fit(size: Vector3) -> void:
	_closed = Vector3(0.0, size.y * 0.4, -size.z * 0.5 - 0.1)
	rotation = Vector3(LEAN, 0.0, 0.0)
	position = _closed


## Abre ou fecha mais um pouco: a borda que a mão segura fica no lugar.
func swing(open: bool) -> void:
	var turn: Vector3 = Vector3(LEAN, SWING if open else 0.0, 0.0)
	var hinge: Vector3 = GRIP * scale.x
	var shut: Basis = Basis.from_euler(Vector3(LEAN, 0.0, 0.0))
	_go(_closed + shut * hinge - Basis.from_euler(turn) * hinge, turn, 0.3)


## Larga no chão, embaixo dos pés de quem caiu, fora do caminho de quem vai finalizar.
func lay(legs: Vector3, lie_back: float) -> void:
	var spot: Vector3 = legs * lie_back * 1.25 + Vector3.UP * THICKNESS * 0.5
	_go(spot, Vector3(PI * 0.5, atan2(-legs.x, -legs.z), 0.0), 0.2)


## Onde a mão segura, no mundo.
func grip() -> Vector3:
	return to_global(GRIP)


func _go(spot: Vector3, turn: Vector3, weight: float) -> void:
	position = position.lerp(spot, weight)
	rotation = rotation.lerp(turn, weight)
