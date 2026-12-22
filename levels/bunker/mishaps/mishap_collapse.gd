class_name MishapCollapse
extends Mishap
## Desabamento: entulho fecha uma porta do caminho. Os atalhos racham e abrem dos dois lados,
## ou o 4 tira o entulho no braço.

const DIG_FRAMES: float = 540.0

var _door: FloorDoor
var _rubble: Node3D = Node3D.new()


func _start() -> void:
	_door = _pick_door()
	if _door == null:
		finish()
		return
	director.map.block(_door)
	for door: FloorDoor in director.map.doors:
		if door.link.kind == FloorLink.Kind.SHORTCUT:
			director.map.unlock(door)
	director.map.add_child(_rubble)
	_rubble.global_position = _door.global_position
	_rubble.rotation.y = _door.rotation.y
	for i: int in 9:
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(0.9, 0.6, 0.8) * (0.7 + 0.12 * (i % 4))
		var stone: MeshInstance3D = MeshInstance3D.new()
		stone.mesh = box
		stone.material_override = director.map.wall_material()
		stone.position = Vector3((i % 5) * 0.62 - 1.25, 0.25 + (i / 5) * 0.5, 0.5 * (i % 3) - 0.5)
		stone.rotation = Vector3(i * 0.7, i * 1.3, i * 0.4)
		_rubble.add_child(stone)
	var station: Station = Station.new().setup(director.squad, 4, DIG_FRAMES)
	director.map.room_node(_door.link.from).add_child(station)
	var inward: Vector3 = FloorMap.center_of(_door.link.from) - _door.global_position
	station.global_position = _door.global_position + inward.normalized() * 2.4
	station.done.connect(finish)
	if director.squad.player.camera:
		director.squad.player.camera.add_trauma(0.7, Vector3.ZERO)


func _stop() -> void:
	if _door:
		director.map.unlock(_door)
	_rubble.queue_free()


## Porta do caminho principal que ninguém abriu ainda.
func _pick_door() -> FloorDoor:
	for door: FloorDoor in director.map.doors:
		var link: FloorLink = door.link
		if door.is_open() or link.kind != FloorLink.Kind.OPEN or director.plan.exit == link.to:
			continue
		if director.plan.rooms[link.from].on_main and director.plan.rooms[link.to].on_main:
			return door
	return null
