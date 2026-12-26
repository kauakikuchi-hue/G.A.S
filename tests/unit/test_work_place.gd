extends GutTest
## Onde cabe um objeto de trabalho da missão: perto do pedido, de frente para a câmera e sem
## fechar a passagem de ninguém.

const ROOM: Rect2i = Rect2i(0, 0, FloorMap.CELL, FloorMap.CELL)
const MIDDLE: Vector2i = Vector2i(8, 8)
## Do ponto pedido ao lugar de quem trabalha.
const NEAR: float = 1.5


## Uma sala com porta nos quatro lados.
func _grid(layout: PackedStringArray) -> PathGrid:
	var grid: PathGrid = PathGrid.new(Vector2i.ONE * FloorMap.CELL)
	for y: int in FloorMap.CELL:
		for x: int in FloorMap.CELL:
			var edge: bool = x in [0, FloorMap.CELL - 1] or y in [0, FloorMap.CELL - 1]
			var door: bool = (x >= 7 and x <= 9) or (y >= 7 and y <= 9)
			var solid: bool = edge and not door
			if not edge:
				solid = RoomLayouts.is_solid(layout[y - 1][x - 1])
			grid.set_solid(Vector2i(x, y), solid)
	return grid


func _tiles_of(layout: PackedStringArray, letters: String) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for y: int in RoomLayouts.SIZE:
		for x: int in RoomLayouts.SIZE:
			if layout[y][x] in letters:
				found.append(Vector2i(x + 1, y + 1))
	return found


func _every_room(kinds: Array[PackedStringArray] = RoomLayouts.ROOMS) -> Array[PackedStringArray]:
	var all: Array[PackedStringArray] = []
	for raw: PackedStringArray in kinds:
		for turn: int in 4:
			for mirrored: bool in [false, true]:
				all.append(RoomLayouts.turned(raw, turn, mirrored))
	return all


func test_cabe_em_toda_sala_perto_do_meio_e_sem_ocupar_o_meio() -> void:
	var heart: Rect2i = Rect2i(7, 7, 3, 3)
	for size: Vector2i in [Vector2i(1, 1), Vector2i(2, 1)]:
		for layout: PackedStringArray in _every_room():
			var grid: PathGrid = _grid(layout)
			var taken: Array[Vector2i] = _tiles_of(layout, "eL")
			var wanted: Vector3 = PathGrid.center_of(MIDDLE)
			var place: WorkPlace = WorkPlace.find(grid, ROOM, wanted, size, taken)
			var what: String = "%s em\n%s" % [size, "\n".join(layout)]
			assert_true(place.fits, what)
			assert_lt(place.spot().distance_to(wanted), NEAR, what)
			assert_false(taken.has(place.stand), what)
			for tile: Vector2i in place.squares():
				var free: bool = not grid.is_blocked(tile) and not heart.has_point(tile)
				assert_true(free and not taken.has(tile), what)


## Bloqueado o lugar, de cada porta ainda se chega às outras, a pé e com o corpo largo.
func test_nao_fecha_passagem_de_ninguem() -> void:
	var doors: Array[Vector2i] = [Vector2i(8, 1), Vector2i(8, 15), Vector2i(1, 8), Vector2i(15, 8)]
	for layout: PackedStringArray in _every_room():
		var grid: PathGrid = _grid(layout)
		var before: Array[bool] = _links(grid, doors)
		var place: WorkPlace = WorkPlace.find(
			grid, ROOM, PathGrid.center_of(MIDDLE), Vector2i(2, 1), _tiles_of(layout, "eL")
		)
		grid.add_block(place.tiles)
		assert_eq(_links(grid, doors), before, "\n".join(layout))
		assert_false(grid.is_blocked(place.stand), "quem trabalha tem onde ficar")


## A IA contorna o veneno: os objetos em volta dele não podem fechar esse contorno.
func test_o_contorno_da_nuvem_continua_aberto() -> void:
	var heart: Vector3 = PathGrid.center_of(MIDDLE)
	var cloud: Array[Vector2i] = PathGrid.tiles_around(
		heart, ModuleToxic.RADIUS + AgentBrain.HAZARD_EDGE
	)
	for layout: PackedStringArray in _every_room():
		var grid: PathGrid = _grid(layout)
		var before: int = grid.parts(ROOM, cloud)
		for kind: WorkKind in ModuleToxic.ORDER:
			var turn: float = ModuleToxic.ORDER.find(kind) * TAU / ModuleToxic.ORDER.size()
			var away: Vector3 = Vector3.BACK.rotated(Vector3.UP, turn) * ModuleToxic.FAR
			var taken: Array[Vector2i] = cloud + _tiles_of(layout, "eL")
			var place: WorkPlace = WorkPlace.find(grid, ROOM, heart + away, kind.size, taken, cloud)
			if place.fits:
				grid.add_block(place.tiles)
		assert_lte(grid.parts(ROOM, cloud), before, "\n".join(layout))


func _links(grid: PathGrid, doors: Array[Vector2i]) -> Array[bool]:
	var found: Array[bool] = []
	for a: Vector2i in doors:
		for b: Vector2i in doors:
			var from: Vector3 = PathGrid.center_of(a)
			var to: Vector3 = PathGrid.center_of(b)
			found.append(a == b or not grid.way(from, to).is_empty())
			found.append(a == b or not grid.wide_way(from, to).is_empty())
	return found


func test_a_frente_fica_para_um_lado_que_a_camera_ve() -> void:
	var open_room: PackedStringArray = RoomLayouts.START[0]
	var grid: PathGrid = _grid(open_room)
	for wanted: Vector2i in [MIDDLE, Vector2i(3, 12), Vector2i(13, 4)]:
		var place: WorkPlace = WorkPlace.find(
			grid, ROOM, PathGrid.center_of(wanted), Vector2i(2, 1), []
		)
		assert_true(place.front in [Vector2i.DOWN, Vector2i.RIGHT])
		var ahead: Vector3 = Vector3.BACK.rotated(Vector3.UP, place.yaw())
		assert_almost_eq(ahead.x, float(place.front.x), 0.001)
		assert_almost_eq(ahead.z, float(place.front.y), 0.001)
		assert_almost_eq(place.away(place.spot()), 0.5, 0.001, "encostado na frente")


func test_nunca_fica_na_frente_da_porta() -> void:
	var grid: PathGrid = _grid(RoomLayouts.START[0])
	for door: Vector2i in [Vector2i(8, 1), Vector2i(8, 15), Vector2i(1, 8), Vector2i(15, 8)]:
		var place: WorkPlace = WorkPlace.find(
			grid, ROOM, PathGrid.center_of(door), Vector2i(1, 1), []
		)
		assert_true(place.fits)
		for tile: Vector2i in place.squares():
			var gap: Vector2i = (tile - door).abs()
			assert_true(gap.x > 1 or gap.y > 1, "porta %s, objeto em %s" % [door, tile])


## O terminal da porta trancada: em todo desenho de sala, dos dois lados de cada porta, inclusive no
## corredor.
func test_o_terminal_cabe_ao_lado_de_toda_porta() -> void:
	var kinds: Array[PackedStringArray] = []
	for list: Array[PackedStringArray] in [
		RoomLayouts.START, RoomLayouts.EXIT, RoomLayouts.ROOMS, RoomLayouts.HALLS
	]:
		kinds.append_array(list)
	var heart: Vector3 = PathGrid.center_of(MIDDLE)
	for layout: PackedStringArray in _every_room(kinds):
		var grid: PathGrid = _grid(layout)
		for way: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
			var door: Vector3 = heart + way * (MIDDLE.x + 0.5)
			var wanted: Vector3 = (
				door - way * MishapLocked.INWARD - way.cross(Vector3.UP) * MishapLocked.ASIDE
			)
			var place: WorkPlace = WorkPlace.find(
				grid, ROOM, wanted, MishapLocked.KIND.size, _tiles_of(layout, "eL")
			)
			var what: String = "porta %s em\n%s" % [way, "\n".join(layout)]
			assert_true(place.fits, what)
			assert_lt(place.spot().distance_to(door), FloorMap.CELL * 0.5, what)


func test_a_distancia_conta_da_beirada_do_objeto() -> void:
	var place: WorkPlace = WorkPlace.of_rect(Rect2i(4, 4, 3, 1), Vector2i.DOWN)
	assert_eq(place.away(Vector3(5.5, 0.0, 4.5)), 0.0, "em cima dele")
	assert_almost_eq(place.away(Vector3(5.5, 3.0, 6.0)), 1.0, 0.001)
	assert_almost_eq(place.away(Vector3(8.0, 0.0, 4.5)), 1.0, 0.001, "pelo lado")
	assert_almost_eq(place.away(Vector3(10.0, 0.0, 9.0)), 5.0, 0.001, "pela quina")
	assert_eq(place.stand, Vector2i(5, 5), "quem trabalha fica no meio da frente")


func test_tirar_o_objeto_devolve_o_chao() -> void:
	var grid: PathGrid = _grid(RoomLayouts.START[0])
	var tiles: Rect2i = Rect2i(5, 6, 2, 1)
	grid.add_block(tiles)
	assert_true(grid.is_blocked(Vector2i(6, 6)))
	assert_false(grid.has_room(Vector2i(6, 7)))
	grid.remove_block(tiles)
	assert_false(grid.is_blocked(Vector2i(6, 6)))
	assert_true(grid.has_room(Vector2i(6, 7)))
