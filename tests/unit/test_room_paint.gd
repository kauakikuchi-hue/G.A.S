extends GutTest
## Pintura do chão das salas: nome, número do andar e seta da saída, sempre em piso livre.

const SIDE: int = FloorMap.CELL
const ROOM: Vector2i = Vector2i(1, 1)
## Folga para a beirada de uma linha, que acompanha a divisa dos quadrados.
const SLACK: float = 0.06
const Shape: GDScript = preload("res://tests/unit/test_room_shape.gd")

var _rooms: RoomSet = load("res://data/rooms/bunker.tres")


## Tema da planta de número `i`, contando entrada, saída, salas e corredores.
static func theme_of(rooms: RoomSet, i: int) -> RoomTheme:
	var room: FloorRoom = FloorRoom.new()
	var groups: Array[Array] = [
		[FloorRoom.Kind.START, RoomLayouts.START.size()],
		[FloorRoom.Kind.EXIT, RoomLayouts.EXIT.size()],
		[FloorRoom.Kind.ROOM, RoomLayouts.ROOMS.size()],
		[FloorRoom.Kind.HALL, RoomLayouts.HALLS.size()],
	]
	for group: Array in groups:
		if i < int(group[1]):
			room.kind = group[0]
			room.number = i
			return rooms.theme_of(room)
		i -= int(group[1])
	return null


func test_pintura_nao_passa_por_baixo_de_objeto_e_sempre_cabe() -> void:
	var under: String = ""
	var missing: String = ""
	for i: int in Shape.all_layouts().size():
		for turns: int in 4:
			var layout: PackedStringArray = RoomLayouts.turned(
				Shape.all_layouts()[i], turns, turns % 2 == 1
			)
			var plan: FloorPlan = Shape.lone_plan(layout, 4)
			var room: FloorRoom = plan.rooms[ROOM]
			var solid: PackedByteArray = RoomLook.solid_mask(plan, room)
			var theme: RoomTheme = theme_of(_rooms, i)
			var steel: PackedByteArray = FloorPaint.walkway(solid, FloorPlan.SIDES, theme.walkway)
			var paint: FloorPaint = FloorPaint.new(solid, steel)
			paint.outline_walkway()
			paint.arrow(Vector2i.RIGHT)
			if not paint.title(theme.title):
				missing += "\nnome: planta %d, giro %d" % [i, turns]
			if not paint.sign_floor("B1"):
				missing += "\nnúmero: planta %d, giro %d" % [i, turns]
			for part: PackedVector3Array in [paint.worn, paint.crisp]:
				under += _under_objects(part, solid, "planta %d, giro %d" % [i, turns])
	assert_eq(under, "", "pintura embaixo de objeto")
	assert_eq(missing, "", "não coube")


## Nome e número se leem inteiros: nenhum móvel entre eles e a câmera, em todas as plantas e giros.
func test_nome_e_numero_nao_ficam_atras_de_movel() -> void:
	var hidden: String = ""
	for i: int in Shape.all_layouts().size():
		var theme: RoomTheme = theme_of(_rooms, i)
		for turns: int in 4:
			var layout: PackedStringArray = RoomLayouts.turned(
				Shape.all_layouts()[i], turns, turns % 2 == 1
			)
			var plan: FloorPlan = Shape.lone_plan(layout, 4)
			var room: FloorRoom = plan.rooms[ROOM]
			var solid: PackedByteArray = RoomLook.solid_mask(plan, room)
			var steel: PackedByteArray = FloorPaint.walkway(solid, FloorPlan.SIDES, theme.walkway)
			var parts: PackedByteArray = WallShape.parts(FloorMap.wall_mask(plan, room), SIDE)
			var pieces: Array[RoomPiece] = RoomPiece.find(plan, room, parts)
			var way: Vector2i = FloorPlan.SIDES[(i + turns) % 4]
			var paint: FloorPaint = RoomLook.paint_of(theme, solid, steel, pieces, way)
			var name: String = "\n%s, giro %d" % [theme.title, turns]
			var before: int = paint.crisp.size()
			if not paint.title(theme.title):
				hidden += name + ": o nome não coube"
			var share: float = _hidden_share(paint.crisp.slice(before), solid)
			if share > 0.0:
				hidden += name + ": %d%% do nome" % ceili(share * 100.0)
			before = paint.worn.size()
			paint.sign_floor("B2")
			share = _hidden_share(paint.worn.slice(before), solid)
			if share > 0.12:
				hidden += name + ": %d%% do número" % roundi(share * 100.0)
	assert_eq(hidden, "")


func test_faixa_da_maquina_fica_fora_dela_e_da_parede() -> void:
	var plan: FloorPlan = Shape.lone_plan(RoomLayouts.ROOMS[8], 4)
	var room: FloorRoom = plan.rooms[ROOM]
	var solid: PackedByteArray = RoomLook.solid_mask(plan, room)
	var steel: PackedByteArray = FloorPaint.walkway(solid, FloorPlan.SIDES, true)
	var paint: FloorPaint = FloorPaint.new(solid, steel)
	var parts: PackedByteArray = WallShape.parts(FloorMap.wall_mask(plan, room), SIDE)
	var machines: int = 0
	for piece: RoomPiece in RoomPiece.find(plan, room, parts):
		if piece.key == "m":
			paint.hatch(piece.area)
			machines += 1
	assert_eq(machines, 4)
	assert_eq(_under_objects(paint.worn, solid, "oficina"), "")


func test_cada_pintura_soma_na_malha_sem_apagar_a_anterior() -> void:
	var plan: FloorPlan = Shape.lone_plan(RoomLayouts.START[0], 4)
	var solid: PackedByteArray = RoomLook.solid_mask(plan, plan.rooms[ROOM])
	var steel: PackedByteArray = FloorPaint.walkway(solid, FloorPlan.SIDES, true)
	var paint: FloorPaint = FloorPaint.new(solid, steel)
	paint.outline_walkway()
	var lines: int = paint.crisp.size()
	# Quatro cantos, cada um com duas beiradas de passarela, dois triângulos por beirada.
	assert_eq(lines, 4 * 2 * 6)
	paint.title("ENTRADA")
	assert_gt(paint.crisp.size(), lines, "o nome entra depois das linhas")
	paint.arrow(Vector2i.RIGHT)
	var arrow: int = paint.worn.size()
	assert_eq(arrow, 5 * 3)
	paint.sign_floor("B1")
	assert_gt(paint.worn.size(), arrow, "o número entra depois da seta")
	assert_eq(FloorPaint.mesh_of(paint.worn).get_faces().size(), paint.worn.size())
	assert_null(FloorPaint.mesh_of(PackedVector3Array()))


func test_tinta_e_vista_de_cima() -> void:
	var solid: PackedByteArray = PackedByteArray()
	solid.resize(SIDE * SIDE)
	var paint: FloorPaint = FloorPaint.new(solid, FloorPaint.walkway(solid, FloorPlan.SIDES, true))
	paint.outline_walkway()
	paint.arrow(Vector2i.UP)
	paint.title("MÁQUINAS")
	paint.sign_floor("B3")
	paint.hatch(Rect2i(3, 3, 2, 2))
	for part: PackedVector3Array in [paint.worn, paint.crisp]:
		for i: int in range(0, part.size(), 3):
			# O Godot mostra o lado de onde os cantos giram como o relógio.
			var facing: float = (part[i + 1] - part[i]).cross(part[i + 2] - part[i]).y
			assert_lte(facing, 0.0001, "triângulo %d virado para baixo" % (i / 3))
			if facing > 0.0001:
				return


func test_passarela_vai_da_porta_ao_meio_e_para_no_obstaculo() -> void:
	var solid: PackedByteArray = PackedByteArray()
	solid.resize(SIDE * SIDE)
	solid[4 * SIDE + 8] = 1
	var steel: PackedByteArray = FloorPaint.walkway(solid, [Vector2i.UP, Vector2i.LEFT], true)
	assert_eq(steel[1 * SIDE + 8], 1, "saindo da porta de cima")
	assert_eq(steel[5 * SIDE + 8], 0, "depois do obstáculo não tem chapa")
	assert_eq(steel[8 * SIDE + 1], 1, "saindo da porta da esquerda")
	assert_eq(steel[8 * SIDE + 8], 1, "chega no meio")
	assert_eq(steel[8 * SIDE + 15], 0, "sem porta não tem chapa")


func test_seta_leva_a_saida_sem_contar_atalho() -> void:
	for number: int in 12:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = number
		var features: Array[StringName] = [&"radio", &"loot"]
		var plan: FloorPlan = FloorPlan.make(rng, 11, features, false)
		for cell: Vector2i in plan.rooms:
			var at: Vector2i = cell
			var walked: int = 0
			while at != plan.exit and walked < plan.rooms.size():
				at += FloorPaint.way_out(plan, at)
				walked += 1
			assert_eq(at, plan.exit, "semente %d, sala %s" % [number, cell])
		assert_eq(FloorPaint.way_out(plan, plan.exit), Vector2i.ZERO, "na saída não há seta")


## Triângulos com algum canto ou o meio em cima de um quadrado fechado.
func _under_objects(paint: PackedVector3Array, solid: PackedByteArray, name: String) -> String:
	for i: int in range(0, paint.size(), 3):
		var middle: Vector3 = (paint[i] + paint[i + 1] + paint[i + 2]) / 3.0
		for spot: Vector3 in [middle, paint[i], paint[i + 1], paint[i + 2]]:
			# Encolhe para o meio: canto na divisa não conta.
			var inside: Vector3 = spot.move_toward(middle, SLACK)
			var tile: Vector2i = Vector2i(floori(inside.x), floori(inside.z))
			if solid[tile.y * SIDE + tile.x] == 1:
				return "\n%s em %s" % [name, tile]
	return ""


## Quanto da tinta some atrás de um móvel de 1,5 m, olhando da câmera do jogo.
func _hidden_share(paint: PackedVector3Array, solid: PackedByteArray) -> float:
	var lost: float = 0.0
	var all: float = 0.0
	for i: int in range(0, paint.size(), 3):
		var size: float = (paint[i + 1] - paint[i]).cross(paint[i + 2] - paint[i]).length()
		var middle: Vector3 = (paint[i] + paint[i + 1] + paint[i + 2]) / 3.0
		all += size
		for step: int in range(1, 7):
			var at: Vector2i = Vector2i(
				floori(middle.x + step * 0.25), floori(middle.z + step * 0.25)
			)
			if at.x >= SIDE - 1 or at.y >= SIDE - 1:
				# A parede da frente é baixa: só esconde o que está encostado nela.
				lost += size if step * 0.25 <= WallShape.LOW else 0.0
				break
			if solid[at.y * SIDE + at.x] == 1:
				lost += size
				break
	return lost / maxf(all, 0.001)
