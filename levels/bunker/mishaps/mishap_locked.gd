class_name MishapLocked
extends Mishap
## Porta trancada no caminho principal: um inimigo carrega o cartão, ou o 3 invade o terminal
## ao lado dela.

const KIND: WorkKind = preload("res://data/work/porta.tres")
## Do meio da porta ao terminal: para dentro da sala e para o lado.
const INWARD: float = 2.2
const ASIDE: float = 2.4

var _door: FloorDoor


func furnish() -> void:
	for door: FloorDoor in director.map.doors:
		if door.link.kind == FloorLink.Kind.LOCKED:
			_door = door
	var middle: Vector3 = FloorMap.center_of(_door.link.from)
	var inward: Vector3 = (middle - _door.global_position).normalized()
	var aside: Vector3 = inward.cross(Vector3.UP)
	station = Station.new().setup(director.squad, KIND)
	station.enabled = false
	station.put(director.map, _door.global_position + inward * INWARD + aside * ASIDE)
	station.done.connect(finish)


func _stop() -> void:
	director.map.unlock(_door)
