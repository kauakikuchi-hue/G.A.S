class_name WorkPlace
extends RefCounted
## Onde fica um objeto em que se trabalha: os quadrados dele, para onde olha e onde a pessoa para. A
## frente dá sempre para um dos dois lados que a câmera vê. Só contas, para testar sem cena.

const FRONTS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.RIGHT]
## Quadrados livres na frente de cada porta, além do vão dela.
const DOORSTEP: int = 2
const DOOR: Vector2i = FloorMap.DOOR

var tiles: Rect2i = Rect2i()
var front: Vector2i = Vector2i.DOWN
## O quadrado de quem trabalha, no meio da frente.
var stand: Vector2i = Vector2i.ZERO
## Falso = não achou lugar: o objeto aparece no ponto pedido, mas não barra ninguém.
var fits: bool = true


## O lugar mais perto de `wanted` em que um objeto de `size` quadrados (largura e fundo) cabe na
## sala sem separar o chão em dois, nem para os corpos largos. Ele nunca ocupa o meio da sala nem a
## frente de uma porta. `taken` são outros quadrados que não servem, nem para quem trabalha; `shut`,
## os que a IA contorna, como o veneno: a volta por fora deles também continua aberta.
static func find(
	grid: PathGrid,
	room: Rect2i,
	wanted: Vector3,
	size: Vector2i,
	taken: Array[Vector2i],
	shut: Array[Vector2i] = []
) -> WorkPlace:
	var narrow: int = grid.parts(room, shut)
	var wide: int = grid.parts(room, [], true)
	for tile: Vector2i in PathGrid.by_distance(room.grow(-1), wanted):
		for way: Vector2i in FRONTS:
			var place: WorkPlace = _behind(tile, way, size)
			if not place._is_free(grid, room, taken):
				continue
			if grid.parts(room, shut + place.squares()) > narrow:
				continue
			if grid.parts(room, place.squares(), true) <= wide:
				return place
	var last: WorkPlace = _behind(PathGrid.tile_of(wanted), Vector2i.DOWN, size)
	last.fits = false
	return last


static func of_rect(rect: Rect2i, way: Vector2i) -> WorkPlace:
	var place: WorkPlace = WorkPlace.new()
	place.tiles = rect
	place.front = way
	if way == Vector2i.DOWN:
		place.stand = Vector2i(rect.position.x + (rect.size.x - 1) / 2, rect.end.y)
	else:
		place.stand = Vector2i(rect.end.x, rect.position.y + (rect.size.y - 1) / 2)
	return place


func squares() -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for y: int in range(tiles.position.y, tiles.end.y):
		for x: int in range(tiles.position.x, tiles.end.x):
			all.append(Vector2i(x, y))
	return all


## Meio do objeto, no chão.
func middle() -> Vector3:
	var at: Vector2 = Vector2(tiles.position) + tiles.size * 0.5
	return Vector3(at.x, 0.0, at.y)


## Giro que leva a frente da peça (+Z) para o lado de quem trabalha.
func yaw() -> float:
	return atan2(front.x, front.y)


## Onde a pessoa para.
func spot() -> Vector3:
	return PathGrid.center_of(stand)


## Do ponto até a beirada do objeto, sem contar a altura.
func away(at: Vector3) -> float:
	var from: Vector3 = (at - middle()).abs()
	var half: Vector2 = tiles.size * 0.5
	return Vector2(maxf(from.x - half.x, 0.0), maxf(from.z - half.y, 0.0)).length()


static func _behind(tile: Vector2i, way: Vector2i, size: Vector2i) -> WorkPlace:
	if way == Vector2i.DOWN:
		var up: Vector2i = Vector2i((size.x - 1) / 2, size.y)
		return of_rect(Rect2i(tile - up, size), way)
	var left: Vector2i = Vector2i(size.y, (size.x - 1) / 2)
	return of_rect(Rect2i(tile - left, Vector2i(size.y, size.x)), way)


func _is_free(grid: PathGrid, room: Rect2i, taken: Array[Vector2i]) -> bool:
	if grid.is_blocked(stand) or taken.has(stand) or not room.grow(-1).encloses(tiles):
		return false
	for tile: Vector2i in squares():
		if grid.is_blocked(tile) or taken.has(tile) or _is_way(room, tile):
			return false
	return true


## O meio da sala e a frente das portas, haja ou não porta naquele lado.
static func _is_way(room: Rect2i, tile: Vector2i) -> bool:
	var at: Vector2i = tile - room.position
	var edge: Vector2i = at.min(room.size - Vector2i.ONE - at)
	var across: bool = at.x >= DOOR.x and at.x <= DOOR.y
	var along: bool = at.y >= DOOR.x and at.y <= DOOR.y
	return (across and (along or edge.y <= DOORSTEP)) or (along and edge.x <= DOORSTEP)
