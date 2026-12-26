class_name RoomPiece
extends RefCounted
## Um objeto da sala: quadrados vizinhos do desenho viram uma peça só. Diz qual é, onde fica e
## para onde olha; quem escolhe o modelo é o tema.

const SIDE: int = FloorMap.CELL

## Letra e tamanho: "c3", "k", "m", "b", "#4x1".
var key: String = ""
var area: Rect2i = Rect2i()
var yaw: float = 0.0


## Na ordem de leitura, do fundo para a frente da sala.
static func find(plan: FloorPlan, room: FloorRoom, parts: PackedByteArray) -> Array[RoomPiece]:
	var found: Array[RoomPiece] = []
	var letters: PackedStringArray = []
	for y: int in SIDE:
		var row: String = ""
		for x: int in SIDE:
			row += FloorMap.letter_at(plan, room, x, y)
		letters.append(row)
	for y: int in SIDE:
		for x: int in SIDE:
			var at: Vector2i = Vector2i(x, y)
			match letters[y][x]:
				"c":
					_add_row(found, letters, at)
				"m":
					if not FloorMap.is_rest_of_machine(plan, room, x, y):
						found.append(_make("m", Rect2i(at, Vector2i(2, 2)), 0.0))
				"k":
					found.append(_make("k", Rect2i(at, Vector2i.ONE), _away_from_wall(at)))
				"b":
					_add_bed(found, letters, at)
	for rect: Rect2i in WallShape.blocks(parts, SIDE, WallShape.Part.BLOCK):
		found.append(of_block(rect))
	return found


## Bloco de parede no meio da sala.
static func of_block(rect: Rect2i) -> RoomPiece:
	var long: int = maxi(rect.size.x, rect.size.y)
	var short: int = mini(rect.size.x, rect.size.y)
	var turn: float = 0.0 if rect.size.x >= rect.size.y else PI * 0.5
	return _make("#%dx%d" % [long, short], rect, turn)


## Meio da peça, no chão da sala.
func middle() -> Vector3:
	var at: Vector2 = Vector2(area.position) + area.size * 0.5
	return Vector3(at.x, 0.0, at.y)


static func _make(new_key: String, new_area: Rect2i, new_yaw: float) -> RoomPiece:
	var piece: RoomPiece = RoomPiece.new()
	piece.key = new_key
	piece.area = new_area
	piece.yaw = new_yaw
	return piece


## Fila de caixas, deitada ou de pé no desenho. Só o primeiro quadrado dela conta.
static func _add_row(found: Array[RoomPiece], letters: PackedStringArray, at: Vector2i) -> void:
	if letters[at.y][at.x - 1] == "c" or letters[at.y - 1][at.x] == "c":
		return
	var wide: int = 1
	while letters[at.y][at.x + wide] == "c":
		wide += 1
	var tall: int = 1
	while letters[at.y + tall][at.x] == "c":
		tall += 1
	var turn: float = 0.0 if wide >= tall else PI * 0.5
	found.append(_make("c%d" % maxi(wide, tall), Rect2i(at, Vector2i(wide, tall)), turn))


static func _add_bed(found: Array[RoomPiece], letters: PackedStringArray, at: Vector2i) -> void:
	for side: Vector2i in FloorPlan.SIDES:
		if letters[at.y + side.y][at.x + side.x] == "x":
			var area: Rect2i = Rect2i(at, Vector2i.ONE).merge(Rect2i(at + side, Vector2i.ONE))
			found.append(_make("b", area, atan2(-side.y, side.x)))


## De costas para a parede mais perto.
static func _away_from_wall(at: Vector2i) -> float:
	var gaps: Array[int] = [at.y, at.x, SIDE - 1 - at.y, SIDE - 1 - at.x]
	var turns: Array[float] = [0.0, PI * 0.5, PI, -PI * 0.5]
	return turns[gaps.find(gaps.min())]
