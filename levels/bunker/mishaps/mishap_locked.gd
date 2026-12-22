class_name MishapLocked
extends Mishap
## Porta trancada no caminho principal: um inimigo carrega o cartão, ou o 3 invade o painel.

const HACK_FRAMES: float = 780.0

var _door: FloorDoor


func _start() -> void:
	for door: FloorDoor in director.map.doors:
		if door.link.kind == FloorLink.Kind.LOCKED:
			_door = door
	var station: Station = Station.new().setup(director.squad, 3, HACK_FRAMES)
	director.map.room_node(_door.link.from).add_child(station)
	var inward: Vector3 = FloorMap.center_of(_door.link.from) - _door.global_position
	station.global_position = _door.global_position + inward.normalized() * 2.4
	station.done.connect(finish)


func _stop() -> void:
	director.map.unlock(_door)
