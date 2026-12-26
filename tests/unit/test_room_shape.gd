extends GutTest
## A aparência da sala não mexe na luta: colisão e caminhos são os de antes, e nenhuma parede
## desenhada esconde quem está na sala.

## Quem tem de aparecer: do pescoço para cima.
const NECK: float = 1.15
## Resumo das caixas de colisão e dos quadrados fechados de cada planta, gravado em 24/12/2026,
## antes de as salas mudarem de cara. Chave: planta e quantas portas.
const BEFORE: Dictionary[String, Array] = {
	"0-4": ["6f2c0196e865", "09032285e431"],
	"0-1": ["d215aa83b3fc", "2d6fa31b03b3"],
	"1-4": ["e6fa2b21b69f", "5c2e4aa5dcd9"],
	"1-1": ["bf729b9d7521", "ce0853fbfd26"],
	"2-4": ["b61f32211384", "0bdf23e82821"],
	"2-1": ["b6d95bcb24dc", "01556173ccce"],
	"3-4": ["94dff6c83d87", "da9b3373b3d8"],
	"3-1": ["f39f3f0ee0e9", "e66a97aa9906"],
	"4-4": ["b0e16d13dbe1", "6b7a94dbddc7"],
	"4-1": ["c523adba6389", "142b4915603c"],
	"5-4": ["ccf8fa298ca0", "eb13f278ec49"],
	"5-1": ["dd08b2fbb6b7", "2b28a08efa39"],
	"6-4": ["2bf63dda241d", "4accd516b4c6"],
	"6-1": ["22032989afa0", "30b43104fc36"],
	"7-4": ["7cf5b100dbf5", "ec048f38c6e4"],
	"7-1": ["e736a38d16dd", "1c3b92004ca4"],
	"8-4": ["23f350b5df6c", "13e04aacb7e3"],
	"8-1": ["5da372ceef91", "c84f6cafcd98"],
	"9-4": ["0b230c5e5f11", "dbc70137c716"],
	"9-1": ["7e354ca57fe7", "2e69539e45e9"],
	"10-4": ["e22aafd69a5a", "839271d8e5c3"],
	"10-1": ["72b2c1dcf36a", "f7fd323fd5b5"],
	"11-4": ["98bcf5ecfa2d", "8775c8d998bc"],
	"11-1": ["d3b0b1937072", "2502b966ec52"],
	"12-4": ["8827281474a3", "d946b69ab45f"],
	"12-1": ["867534c5c280", "264198e99bfa"],
	"13-4": ["599a812a0f73", "fd1775b7d335"],
	"13-1": ["14dd799fd269", "267d22dff560"],
	"14-4": ["bd843d7b1eb4", "a0c8e45ab81a"],
	"14-1": ["4066aa75d4dd", "db4418033b7e"],
	"15-4": ["d9615778e0e3", "2f25f9d8d8df"],
	"15-1": ["a80ae30a3935", "482fbae46dac"],
}


static func all_layouts() -> Array[PackedStringArray]:
	var all: Array[PackedStringArray] = []
	for some: Array[PackedStringArray] in [
		RoomLayouts.START, RoomLayouts.EXIT, RoomLayouts.ROOMS, RoomLayouts.HALLS
	]:
		all.append_array(some)
	return all


## Uma sala sozinha, com porta em `sides` lados.
static func lone_plan(layout: PackedStringArray, sides: int) -> FloorPlan:
	var plan: FloorPlan = FloorPlan.new()
	var room: FloorRoom = FloorRoom.new()
	room.cell = Vector2i(1, 1)
	room.layout = layout
	plan.rooms[room.cell] = room
	for i: int in sides:
		var link: FloorLink = FloorLink.new()
		link.from = room.cell
		link.to = room.cell + FloorPlan.SIDES[i]
		plan.links.append(link)
	return plan


func after_each() -> void:
	PathGrid.current = null


func test_colisao_e_caminhos_iguais_aos_de_antes() -> void:
	var data: FloorData = load("res://data/floor_1.tres")
	var layouts: Array[PackedStringArray] = all_layouts()
	assert_eq(layouts.size() * 2, BEFORE.size())
	for i: int in layouts.size():
		for sides: int in [4, 1]:
			var map: FloorMap = FloorMap.new()
			add_child(map)
			map.build(lone_plan(layouts[i], sides), data)
			var now: Array = [_boxes(map).md5_text().left(12), _tiles(map).md5_text().left(12)]
			assert_eq(now, BEFORE["%d-%d" % [i, sides]], "planta %d com %d portas" % [i, sides])
			map.free()


func test_a_cabeca_de_quem_esta_na_sala_sempre_aparece() -> void:
	var worst: String = ""
	for layout: PackedStringArray in all_layouts():
		for turns: int in 4:
			var plan: FloorPlan = lone_plan(RoomLayouts.turned(layout, turns, turns % 2 == 1), 4)
			var room: FloorRoom = plan.rooms[Vector2i(1, 1)]
			var walls: PackedByteArray = FloorMap.wall_mask(plan, room)
			var tall: PackedFloat32Array = _heights(WallShape.parts(walls, FloorMap.CELL))
			for y: int in FloorMap.CELL:
				for x: int in FloorMap.CELL:
					if walls[y * FloorMap.CELL + x] == 1:
						continue
					if _is_hidden(tall, Vector2(x + 0.5, y + 0.5)):
						worst += "\nplanta %s, quadrado %d %d" % [layout[0], x, y]
	assert_eq(worst, "", "alguém some atrás de parede")


func test_a_parede_da_frente_e_baixa_e_a_do_fundo_e_inteira() -> void:
	var plan: FloorPlan = lone_plan(RoomLayouts.START[0], 0)
	var side: int = FloorMap.CELL
	var parts: PackedByteArray = WallShape.parts(
		FloorMap.wall_mask(plan, plan.rooms[Vector2i(1, 1)]), side
	)
	for i: int in side:
		assert_eq(parts[i], WallShape.Part.BACK, "fundo da direita")
		assert_eq(parts[i * side], WallShape.Part.BACK, "fundo da esquerda")
		if i > 0:
			assert_eq(parts[(side - 1) * side + i], WallShape.Part.FRONT, "frente da esquerda")
			assert_eq(parts[i * side + side - 1], WallShape.Part.FRONT, "frente da direita")


func test_bloco_no_meio_da_sala_tem_altura_de_protecao() -> void:
	assert_gte(WallShape.COVER, 1.0, "menos que isto parece meia proteção")
	var plan: FloorPlan = lone_plan(RoomLayouts.ROOMS[7], 4)
	var parts: PackedByteArray = WallShape.parts(
		FloorMap.wall_mask(plan, plan.rooms[Vector2i(1, 1)]), FloorMap.CELL
	)
	# Os quatro pilares têm gente em volta: nenhum pode ser inteiro.
	for spot: Vector2i in [Vector2i(4, 4), Vector2i(12, 4), Vector2i(4, 12), Vector2i(12, 12)]:
		assert_eq(parts[spot.y * FloorMap.CELL + spot.x], WallShape.Part.BLOCK)


func _heights(parts: PackedByteArray) -> PackedFloat32Array:
	var tall: PackedFloat32Array = PackedFloat32Array()
	for part: int in parts:
		tall.append(WallShape.height_of(part as WallShape.Part, 1.0))
	return tall


## Se a linha do pescoço até a câmera atravessa alguma parede desenhada.
func _is_hidden(tall: PackedFloat32Array, feet: Vector2) -> bool:
	var way: Vector3 = IsoCamera.compute_offset(35.0, 45.0, 1.0)
	var step: float = 0.02
	var at: Vector3 = Vector3(feet.x, NECK, feet.y)
	while at.y < WallShape.FULL:
		at += way * step
		var tile: Vector2i = Vector2i(floori(at.x), floori(at.z))
		if tile.x >= FloorMap.CELL or tile.y >= FloorMap.CELL:
			return false
		if tall[tile.y * FloorMap.CELL + tile.x] > at.y:
			return true
	return false


func _boxes(map: FloorMap) -> String:
	var found: PackedStringArray = []
	for node: Node in map.find_children("*", "CollisionShape3D", true, false):
		var shape: CollisionShape3D = node as CollisionShape3D
		if shape.get_parent() is FloorDoor:
			continue
		var size: Vector3 = (shape.shape as BoxShape3D).size
		found.append(
			(
				"%s %s"
				% [shape.position.snapped(Vector3.ONE * 0.001), size.snapped(Vector3.ONE * 0.001)]
			)
		)
	found.sort()
	return "\n".join(found)


func _tiles(map: FloorMap) -> String:
	var found: String = ""
	for y: int in FloorMap.CELL:
		for x: int in FloorMap.CELL:
			var tile: Vector2i = Vector2i(1, 1) * FloorMap.CELL + Vector2i(x, y)
			found += "1" if map.grid.is_blocked(tile) else "0"
	return found
