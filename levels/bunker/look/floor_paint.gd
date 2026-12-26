class_name FloorPaint
extends RefCounted
## A pintura do chão de uma sala: contorno da passarela, nome, número do andar, seta da saída,
## faixa listrada das máquinas e vaga das caixas. Nunca passa por baixo de um objeto.

const SIDE: int = FloorMap.CELL
const FONT: Font = preload("res://ui/style/gas_heavy.ttf")
## Uma malha por letra, feitas por art_source/bunker/letras.py: o TextMesh não fecha esta fonte.
const LETTERS: PackedScene = preload("res://levels/bunker/pieces/letras.glb")
const HEIGHT: float = 0.012
const LINE: float = 0.09
const TITLE_SIZE: float = 0.86
const SIGN_SIZE: float = 3.7
## Tamanhos que o nome e o número tentam, do maior para o menor, até caber sem móvel na frente.
const TITLE_STEPS: Array[float] = [1.0, 0.85, 0.7]
const SIGN_STEPS: Array[float] = [1.0, 0.8, 0.6, 0.45]
## Onde nome e número ficam quando há lugar: na amostra aprovada.
const TITLE_SPOT: Vector2 = Vector2(4.0, 8.5)
const SIGN_SPOT: Vector2 = Vector2(8.5, 13.5)
## Seta apontando para +x, com o meio na origem.
const ARROW: Array[Vector2] = [
	Vector2(0.2, -0.6),
	Vector2(1.1, 0.0),
	Vector2(0.2, 0.6),
	Vector2(0.2, 0.22),
	Vector2(-1.1, 0.22),
	Vector2(-1.1, -0.22),
	Vector2(0.2, -0.22),
]
## Metros do meio da sala até a seta.
const ARROW_OUT: float = 5.5
## Quanto chão um móvel cobre atrás dele em x e em z: a câmera olha na diagonal, então um móvel de
## 1,5 m, o mais alto que segura tiro, cobre 1,5 m em cada um. Conferido a cada meio metro.
const COVERED: Array[float] = [0.5, 1.0, 1.5]
## Pontos de um quadrado em que se confere isso: o meio e os dois lados que a diagonal separa.
const CORNERS: Array[Vector2] = [Vector2(0.5, 0.5), Vector2(0.15, 0.85), Vector2(0.85, 0.15)]

static var _letters: Dictionary[String, Mesh] = {}

## Triângulos da pintura que o pé gasta: número, seta, faixas.
var worn: PackedVector3Array = PackedVector3Array()
## Triângulos das linhas e do nome, que ficam legíveis.
var crisp: PackedVector3Array = PackedVector3Array()

var _solid: PackedByteArray = PackedByteArray()
var _taken: PackedByteArray = PackedByteArray()
var _steel: PackedByteArray = PackedByteArray()


## 1 onde o chão é chapa: de cada porta até o meio, parando no que estiver no caminho.
static func walkway(
	solid: PackedByteArray, doors: Array[Vector2i], wanted: bool
) -> PackedByteArray:
	var steel: PackedByteArray = PackedByteArray()
	steel.resize(SIDE * SIDE)
	var middle: Vector2i = Vector2i.ONE * (SIDE / 2)
	for door: Vector2i in doors:
		var across: Vector2i = Vector2i(door.y, door.x).abs()
		var reach: int = SIDE / 2 if wanted else 0
		for i: int in range(SIDE / 2, SIDE / 2 - reach - 1, -1):
			var row: Array[Vector2i] = []
			for j: int in range(-1, 2):
				row.append(middle + door * i + across * j)
			if row.any(func(at: Vector2i) -> bool: return solid[at.y * SIDE + at.x] == 1):
				break
			for at: Vector2i in row:
				steel[at.y * SIDE + at.x] = 1
	if wanted:
		for i: int in 9:
			var at: Vector2i = middle + Vector2i(i % 3 - 1, i / 3 - 1)
			steel[at.y * SIDE + at.x] = 1 - solid[at.y * SIDE + at.x]
	return steel


## Lado da porta que leva à saída, sem contar atalho. Zero na própria saída.
static func way_out(plan: FloorPlan, from: Vector2i) -> Vector2i:
	if from == plan.exit:
		return Vector2i.ZERO
	var steps: Dictionary[Vector2i, int] = {plan.exit: 0}
	var line: Array[Vector2i] = [plan.exit]
	while not line.is_empty():
		var cell: Vector2i = line.pop_front()
		for link: FloorLink in plan.links:
			if link.kind == FloorLink.Kind.SHORTCUT or not link.joins(cell):
				continue
			var next: Vector2i = link.other(cell)
			if next == from:
				return cell - from
			if not steps.has(next):
				steps[next] = steps[cell] + 1
				line.append(next)
	return Vector2i.ZERO


func _init(solid: PackedByteArray, steel: PackedByteArray) -> void:
	_solid = solid
	_taken = solid.duplicate()
	_steel = steel


## Malha de um dos dois tipos de tinta, ou nada quando não há o que pintar.
static func mesh_of(paint: PackedVector3Array) -> ArrayMesh:
	if paint.is_empty():
		return null
	var up: PackedVector3Array = PackedVector3Array()
	up.resize(paint.size())
	up.fill(Vector3.UP)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = paint
	arrays[Mesh.ARRAY_NORMAL] = up
	var mesh: ArrayMesh = ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


## Reserva quadrados para uma peça rente ao chão.
func reserve(area: Rect2i) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			_taken[y * SIDE + x] = 1


## Linha branca entre a passarela e o resto do piso.
func outline_walkway() -> void:
	for along_x: bool in [true, false]:
		for line: int in range(2, SIDE - 1):
			var start: int = -1
			for i: int in range(1, SIDE):
				var here: Vector2i = Vector2i(i, line) if along_x else Vector2i(line, i)
				var before: Vector2i = here - (Vector2i.DOWN if along_x else Vector2i.RIGHT)
				if i < SIDE - 1 and _is_edge(here, before):
					start = i if start < 0 else start
				elif start >= 0:
					var a: Vector2 = Vector2(start, line) if along_x else Vector2(line, start)
					var b: Vector2 = Vector2(i, line) if along_x else Vector2(line, i)
					_fill(crisp, Rect2(a, b - a).grow(LINE * 0.5))
					start = -1


## Contorno da vaga de uma fila de caixas.
func bay(area: Rect2i) -> void:
	var outer: Rect2 = _inside(Rect2(area).grow_individual(0.35, 0.3, 0.35, 0.3))
	var inner: Rect2 = outer.grow(-LINE)
	_fill(worn, Rect2(outer.position, Vector2(outer.size.x, LINE)))
	_fill(worn, Rect2(outer.position.x, inner.end.y, outer.size.x, LINE))
	_fill(worn, Rect2(outer.position.x, inner.position.y, LINE, inner.size.y))
	_fill(worn, Rect2(inner.end.x, inner.position.y, LINE, inner.size.y))
	reserve(area.grow(1).intersection(Rect2i(0, 0, SIDE, SIDE)))


## Faixa listrada em volta de uma máquina.
func hatch(area: Rect2i) -> void:
	# Entre duas máquinas próximas cada uma fica com a sua metade.
	var around: Rect2 = Rect2(area).grow(0.64 if _is_alone(area) else 0.5)
	var outer: PackedVector2Array = _corners(_inside(around))
	var inner: PackedVector2Array = _corners(Rect2(area).grow(0.2))
	var middle: Vector2 = around.get_center()
	for i: int in range(-8, 9):
		var a: float = i * 0.44
		var stripe: PackedVector2Array = [
			middle + Vector2(a - 3.0, -3.0),
			middle + Vector2(a - 2.78, -3.0),
			middle + Vector2(a + 3.22, 3.0),
			middle + Vector2(a + 3.0, 3.0),
		]
		for part: PackedVector2Array in Geometry2D.intersect_polygons(stripe, outer):
			for left: PackedVector2Array in Geometry2D.clip_polygons(part, inner):
				_polygon(worn, left)
	reserve(area.grow(1).intersection(Rect2i(0, 0, SIDE, SIDE)))


## Nome da sala, do tamanho de um quadrado. Devolve falso se não houver lugar.
func title(words: String) -> bool:
	return _write_clear(crisp, words, TITLE_SIZE, TITLE_STEPS, TITLE_SPOT, true)


## Número do andar, o maior que couber fora da passarela.
func sign_floor(words: String) -> bool:
	return _write_clear(worn, words, SIGN_SIZE, SIGN_STEPS, SIGN_SPOT, false)


func arrow(side: Vector2i) -> void:
	var middle: Vector2 = Vector2.ONE * SIDE * 0.5 + Vector2(side) * ARROW_OUT
	var area: Rect2i = Rect2i(Vector2i(middle), Vector2i.ONE).grow(1)
	if side == Vector2i.ZERO or not _is_free(area):
		return
	var shape: PackedVector2Array = PackedVector2Array()
	for point: Vector2 in ARROW:
		shape.append(middle + point.rotated(Vector2(side).angle()))
	_polygon(worn, shape)
	reserve(area)


## O maior tamanho que se lê inteiro. Sem nenhum assim, o maior que couber, no lugar menos coberto.
func _write_clear(
	paint: PackedVector3Array,
	words: String,
	size: float,
	steps: Array[float],
	near: Vector2,
	on_steel: bool
) -> bool:
	for clear: bool in [true, false]:
		for step: float in steps:
			if _write(paint, words, size * step, near, on_steel, clear):
				return true
	return false


func _write(
	paint: PackedVector3Array,
	words: String,
	size: float,
	near: Vector2,
	on_steel: bool,
	clear: bool
) -> bool:
	var line: Dictionary[float, Mesh] = {}
	var box: AABB = AABB()
	for i: int in words.length():
		var letter: Mesh = _letter(words[i])
		if letter:
			var start: float = FONT.get_string_size(words.left(i), 0, -1, 1000).x * 0.001
			var around: AABB = letter.get_aabb()
			around.position.x += start
			box = around if line.is_empty() else box.merge(around)
			line[start] = letter
	var need: Vector2i = Vector2i(ceili(box.size.x * size + 0.2), ceili(box.size.z * size))
	var best: Rect2i = Rect2i()
	var least: float = INF
	for upward: bool in [false, true]:
		var wide: Vector2i = Vector2i(need.y, need.x) if upward else need
		for y: int in range(1, SIDE - wide.y):
			for x: int in range(1, SIDE - wide.x):
				var area: Rect2i = Rect2i(Vector2i(x, y), wide)
				# De pé ele se lê subindo a tela: só quando deitado não couber por perto.
				var cost: float = Vector2(area.get_center()).distance_to(near) + int(upward) * 4.0
				if cost >= least or not _is_free(area) or not _is_one_floor(area, on_steel):
					continue
				var covered: int = _covered(area)
				cost += covered * 4.0
				if cost < least and not (clear and covered > 0):
					best = area
					least = cost
	if best.size == Vector2i.ZERO:
		return false
	var turn: Basis = Basis(Vector3.UP, PI * 0.5 if best.size != need else 0.0) * size
	var middle: Vector2 = Vector2(best.position) + best.size * 0.5
	var place: Transform3D = Transform3D(turn, Vector3(middle.x, HEIGHT, middle.y))
	place = place.translated_local(-box.get_center())
	for start: float in line:
		paint.append_array(place.translated_local(Vector3.RIGHT * start) * line[start].get_faces())
	reserve(best)
	return true


static func _letter(char: String) -> Mesh:
	if _letters.is_empty():
		var sheet: Node = LETTERS.instantiate()
		for node: Node in sheet.find_children("*", "MeshInstance3D", true, false):
			_letters[String.chr(node.name.substr(1).hex_to_int())] = (node as MeshInstance3D).mesh
		sheet.free()
	return _letters.get(char)


func _is_edge(a: Vector2i, b: Vector2i) -> bool:
	var i: int = a.y * SIDE + a.x
	var j: int = b.y * SIDE + b.x
	return _taken[i] == 0 and _taken[j] == 0 and _steel[i] != _steel[j]


func _is_free(area: Rect2i) -> bool:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if _taken[y * SIDE + x] == 1:
				return false
	return true


## Quantos quadrados desta área ficam atrás de um objeto, para a câmera.
func _covered(area: Rect2i) -> int:
	var count: int = 0
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			count += int(CORNERS.any(_is_behind.bind(Vector2(x, y))))
	return count


## Há móvel, ou a parede baixa da frente, entre este ponto do quadrado e a câmera.
func _is_behind(corner: Vector2, tile: Vector2) -> bool:
	var spot: Vector2 = tile + corner
	if maxf(spot.x, spot.y) + WallShape.LOW > SIDE - 1.0:
		return true
	for away: float in COVERED:
		var front: Vector2i = Vector2i(spot + Vector2.ONE * away)
		if front.x >= SIDE - 1 or front.y >= SIDE - 1:
			return false
		if _solid[front.y * SIDE + front.x] == 1:
			return true
	return false


## Letra não atravessa a beirada da passarela.
func _is_one_floor(area: Rect2i, steel_too: bool) -> bool:
	var first: int = _steel[area.position.y * SIDE + area.position.x]
	if first == 1 and not steel_too:
		return false
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			if _steel[y * SIDE + x] != first:
				return false
	return true


## Nenhum outro objeto a um quadrado de distância.
func _is_alone(area: Rect2i) -> bool:
	for y: int in range(maxi(area.position.y - 1, 1), mini(area.end.y + 1, SIDE - 1)):
		for x: int in range(maxi(area.position.x - 1, 1), mini(area.end.x + 1, SIDE - 1)):
			if not area.has_point(Vector2i(x, y)) and _taken[y * SIDE + x] == 1:
				return false
	return true


func _inside(area: Rect2) -> Rect2:
	return area.intersection(Rect2(1.0, 1.0, SIDE - 2.0, SIDE - 2.0).grow(-0.04))


func _corners(area: Rect2) -> PackedVector2Array:
	return PackedVector2Array(
		[
			area.position,
			Vector2(area.end.x, area.position.y),
			area.end,
			Vector2(area.position.x, area.end.y),
		]
	)


func _fill(paint: PackedVector3Array, area: Rect2) -> void:
	_polygon(paint, _corners(area))


func _polygon(paint: PackedVector3Array, shape: PackedVector2Array) -> void:
	# O Godot desenha a face cujos cantos giram como o relógio; vista de cima, z desce a tela.
	if not Geometry2D.is_polygon_clockwise(shape):
		shape.reverse()
	for i: int in Geometry2D.triangulate_polygon(shape):
		paint.append(Vector3(shape[i].x, HEIGHT, shape[i].y))
