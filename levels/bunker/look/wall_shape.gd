class_name WallShape
extends RefCounted
## Que altura de parede aparece em cada quadrado de uma sala. É só aparência: a colisão é sempre
## inteira. A câmera olha de +x +z para -x -z, então o fundo são os lados x = 0 e z = 0.

enum Part {
	NONE,
	## Fundo: inteira na sala do agente desta tela, baixa nas outras.
	BACK,
	## Frente: sempre baixa.
	FRONT,
	## Bloco no meio da sala: altura de proteção, para a cabeça de quem está atrás aparecer.
	BLOCK,
}

const FULL: float = 2.0
const LOW: float = 0.42
const COVER: float = 1.1
## Quantos quadrados, na diagonal da câmera, uma parede inteira esconde atrás dela.
const SHADOW: int = 2
const NEXT: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]


## `raised` vai de 0 (sala vizinha) a 1 (sala do agente desta tela).
static func height_of(part: Part, raised: float) -> float:
	match part:
		Part.BACK:
			return lerpf(LOW, FULL, raised)
		Part.FRONT:
			return LOW
		Part.BLOCK:
			return COVER
	return 0.0


## O que cada quadrado da sala é. `walls` tem 1 onde há parede, linha por linha.
static func parts(walls: PackedByteArray, side: int) -> PackedByteArray:
	var out: PackedByteArray = PackedByteArray()
	out.resize(side * side)
	for i: int in walls.size():
		var at: Vector2i = Vector2i(i % side, i / side)
		if walls[i] == 0 or out[i] != Part.NONE:
			continue
		if at.x == 0 or at.y == 0:
			out[i] = Part.BACK
		elif at.x == side - 1 or at.y == side - 1:
			out[i] = Part.FRONT
		else:
			var block: Array[Vector2i] = _block_around(walls, side, at)
			var part: Part = Part.BACK
			for tile: Vector2i in block:
				if _hides_floor(walls, side, tile):
					part = Part.BLOCK
			for tile: Vector2i in block:
				out[tile.y * side + tile.x] = part
	return out


## Junta quadrados vizinhos com este valor em retângulos compridos: menos peças para desenhar e
## para colidir.
static func blocks(mask: PackedByteArray, side: int, value: int) -> Array[Rect2i]:
	var left: PackedByteArray = mask.duplicate()
	var gone: int = value + 1
	var found: Array[Rect2i] = []
	for y: int in side:
		for x: int in side:
			if left[y * side + x] != value:
				continue
			var wide: int = 1
			while x + wide < side and left[y * side + x + wide] == value:
				wide += 1
			var tall: int = 1
			while y + tall < side and _row_full(left, side, Rect2i(x, y + tall, wide, 1), value):
				tall += 1
			for ty: int in tall:
				for tx: int in wide:
					left[(y + ty) * side + x + tx] = gone
			found.append(Rect2i(x, y, wide, tall))
	return found


static func _row_full(mask: PackedByteArray, side: int, row: Rect2i, value: int) -> bool:
	for i: int in row.size.x:
		if mask[row.position.y * side + row.position.x + i] != value:
			return false
	return true


## Todas as paredes de dentro da sala ligadas a esta.
static func _block_around(walls: PackedByteArray, side: int, from: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = [from]
	var inside: Rect2i = Rect2i(1, 1, side - 2, side - 2)
	var i: int = 0
	while i < found.size():
		for step: Vector2i in NEXT:
			var next: Vector2i = found[i] + step
			if not inside.has_point(next) or walls[next.y * side + next.x] == 0:
				continue
			if not found.has(next):
				found.append(next)
		i += 1
	return found


static func _hides_floor(walls: PackedByteArray, side: int, tile: Vector2i) -> bool:
	for y: int in range(maxi(tile.y - SHADOW, 0), tile.y + 1):
		for x: int in range(maxi(tile.x - SHADOW, 0), tile.x + 1):
			if walls[y * side + x] == 0:
				return true
	return false
