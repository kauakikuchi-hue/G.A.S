class_name MishapCollapse
extends Mishap
## Desabamento: entulho fecha uma porta do caminho. Os atalhos racham e abrem dos dois lados,
## ou o 4 tira o entulho no braço.

const KIND: WorkKind = preload("res://data/work/entulho.tres")
const CHUNKS: Array[PackedScene] = [
	preload("res://levels/bunker/pieces/entulho_1.glb"),
	preload("res://levels/bunker/pieces/entulho_2.glb"),
	preload("res://levels/bunker/pieces/entulho_3.glb"),
]
const COUNT: int = 12
const PER_LAYER: int = 5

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
	_pile_up()
	var inward: Vector3 = FloorMap.center_of(_door.link.from) - _door.global_position
	inward = inward.normalized()
	var where: WorkPlace = WorkPlace.new()
	where.tiles = Rect2i(PathGrid.tile_of(_door.global_position + inward), Vector2i.ONE)
	where.stand = PathGrid.tile_of(_door.global_position + inward * 2.4)
	station = Station.new().setup(director.squad, KIND)
	station.spot.objects = [_rubble] as Array[Node3D]
	station.stand(director.map.room_node(_door.link.from), where)
	station.done.connect(finish)
	if director.squad.player.camera:
		director.squad.player.camera.add_trauma(0.7, Vector3.ZERO)


func _stop() -> void:
	if _door:
		director.map.unlock(_door)
	_rubble.queue_free()


## O monte some de cima para baixo conforme o 4 tira os pedaços.
func _physics_process(_delta: float) -> void:
	if not _running or station == null:
		return
	var left: int = ceili((1.0 - station.progress()) * COUNT)
	for i: int in _rubble.get_child_count():
		(_rubble.get_child(i) as Node3D).visible = i < left


## Três camadas, cada uma mais estreita, com os pedaços virados para todo lado.
func _pile_up() -> void:
	for i: int in COUNT:
		var layer: int = i / PER_LAYER
		var chunk: Node3D = CHUNKS[i % CHUNKS.size()].instantiate()
		var wide: float = 2.7 - layer * 0.8
		chunk.position = Vector3(
			((i % PER_LAYER) / (PER_LAYER - 1.0) - 0.5) * wide,
			layer * 0.42,
			0.42 * ((i * 2) % 3 - 1) * (1.0 - layer * 0.3)
		)
		chunk.rotation = Vector3(0.25 * sin(i * 1.7), i * 1.3, 0.25 * cos(i * 2.3))
		_rubble.add_child(chunk)


## Porta do caminho principal que ninguém abriu ainda.
func _pick_door() -> FloorDoor:
	for door: FloorDoor in director.map.doors:
		var link: FloorLink = door.link
		if door.is_open() or link.kind != FloorLink.Kind.OPEN or director.plan.exit == link.to:
			continue
		if director.plan.rooms[link.from].on_main and director.plan.rooms[link.to].on_main:
			return door
	return null
