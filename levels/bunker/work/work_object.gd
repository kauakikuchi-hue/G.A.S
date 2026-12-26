class_name WorkObject
extends Node3D
## Um objeto de trabalho posto na sala: o desenho, o corpo sólido e os quadrados que ele ocupa. O nó
## fica no meio do objeto, com a frente em +Z; a pessoa para em `place.spot()`.

## Altura do corpo sólido: para tiro, como todo objeto alto da sala.
const TALL: float = 1.1

var kind: WorkKind
var place: WorkPlace
var prop: WorkProp
## Nulo quando o objeto não barra ninguém.
var body: StaticBody3D

var _grid: PathGrid


func furnish(new_kind: WorkKind) -> void:
	kind = new_kind
	prop = WorkProp.make(kind)
	add_child(prop)


## Acha um lugar perto de `wanted` e deixa o objeto lá. `taken` são quadrados que não servem, e
## `shut`, os que a IA contorna.
func put(
	map: FloorMap, wanted: Vector3, taken: Array[Vector2i] = [], shut: Array[Vector2i] = []
) -> void:
	var cell: Vector2i = FloorMap.cell_of(wanted)
	var room: Rect2i = Rect2i(cell * FloorMap.CELL, Vector2i.ONE * FloorMap.CELL)
	var busy: Array[Vector2i] = taken + _kept_clear(map, cell)
	stand(map.room_node(cell), WorkPlace.find(map.grid, room, wanted, kind.size, busy, shut))
	if kind.solid and place.fits:
		_grid = map.grid
		_grid.add_block(place.tiles)
		solidify()


## Só o desenho, num lugar já escolhido.
func stand(room: Node3D, where: WorkPlace) -> void:
	place = where
	room.add_child(self)
	global_transform = Transform3D(Basis(Vector3.UP, place.yaw()), place.middle())


## Um pouco menor que os quadrados, como os outros objetos da sala.
func solidify() -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(kind.size.x - FloorMap.PROP_SLACK, TALL, kind.size.y - FloorMap.PROP_SLACK)
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position.y = TALL * 0.5
	body = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.add_child(shape)
	add_child(body)


## As caixas e onde os mutantes entram, com folga em volta para os grandes.
static func _kept_clear(map: FloorMap, cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for spot: Vector3 in map.spots(cell, "L"):
		found.append(PathGrid.tile_of(spot))
	for spot: Vector3 in map.spots(cell, "e"):
		for y: int in range(-1, 2):
			for x: int in range(-1, 2):
				found.append(PathGrid.tile_of(spot) + Vector2i(x, y))
	return found


func _exit_tree() -> void:
	if _grid:
		_grid.remove_block(place.tiles)
		_grid = null
