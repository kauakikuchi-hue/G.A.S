extends GutTest
## Temas das salas: todo objeto do desenho tem um modelo do tamanho certo, nada que segura tiro
## parece meia proteção e nenhuma cor da luta entra em móvel, chão ou lâmpada.

const Shape: GDScript = preload("res://tests/unit/test_room_shape.gd")
const Paint: GDScript = preload("res://tests/unit/test_room_paint.gd")
const SURFACES: String = "res://levels/bunker/surface/"
## Cama é meia proteção: só segura passagem.
const LOW: Array[String] = ["b"]
## Tamanho de cada objeto do desenho, em quadrados: comprimento e fundo.
const SIZES: Dictionary[String, Vector2] = {
	"k": Vector2(1, 1),
	"m": Vector2(2, 2),
	"b": Vector2(2, 1),
}
## Quanto uma peça pode passar da colisão: cano, alavanca e braço, nunca o corpo dela.
const SPILL: float = 0.3
## Cores que na luta querem dizer alguma coisa: perigo, gás, cura e dano do jogador.
const RESERVED: Array[Color] = [
	Color(0.9, 0.16, 0.12),
	Color(0.6, 0.25, 0.85),
	GasFx.TECH,
	HitSpark.COLOR_PLAYER,
]

var _rooms: RoomSet = load("res://data/rooms/bunker.tres")


func test_todo_objeto_do_desenho_tem_modelo() -> void:
	var missing: String = ""
	for i: int in Shape.all_layouts().size():
		var theme: RoomTheme = _theme(i)
		assert_ne(theme.title, "", "planta %d" % i)
		assert_not_null(theme.ground, "planta %d" % i)
		for turns: int in 4:
			var layout: PackedStringArray = RoomLayouts.turned(
				Shape.all_layouts()[i], turns, turns % 2 == 1
			)
			var plan: FloorPlan = Shape.lone_plan(layout, 4)
			var room: FloorRoom = plan.rooms[Vector2i(1, 1)]
			var parts: PackedByteArray = WallShape.parts(
				FloorMap.wall_mask(plan, room), FloorMap.CELL
			)
			for piece: RoomPiece in RoomPiece.find(plan, room, parts):
				# Bloco sem modelo vira concreto; móvel sem modelo seria uma parede invisível.
				if not piece.key.begins_with("#") and not theme.pieces.has(piece.key):
					missing += "\n%s: %s" % [theme.title, piece.key]
	assert_eq(missing, "")


func test_peca_cabe_no_objeto_e_segura_tiro_com_um_metro() -> void:
	var wrong: String = ""
	for i: int in Shape.all_layouts().size():
		var theme: RoomTheme = _theme(i)
		for key: String in theme.pieces:
			if key.begins_with("+"):
				continue
			var tiles: Vector2 = _tiles(key)
			for scene: PackedScene in theme.pieces[key]:
				var box: AABB = _box(scene)
				var name: String = "\n%s %s" % [key, scene.resource_path.get_file()]
				var out: Vector2 = Vector2(
					maxf(-box.position.x, box.end.x), maxf(-box.position.z, box.end.z)
				)
				if out.x > tiles.x * 0.5 + SPILL or out.y > tiles.y * 0.5 + SPILL:
					wrong += "%s passa da colisão: %s" % [name, out]
				if box.size.x < tiles.x * 0.8 or box.size.z < tiles.y * 0.4:
					wrong += "%s é pequena para a colisão: %s" % [name, box.size]
				if box.end.y < 1.0 and key not in LOW:
					wrong += "%s parece meia proteção: %.2f m" % [name, box.end.y]
				if absf(box.position.y) > 0.05:
					wrong += "%s não está no chão: %.2f" % [name, box.position.y]
	assert_eq(wrong, "")


func test_o_que_fica_no_caminho_e_rente_ao_chao() -> void:
	for i: int in Shape.all_layouts().size():
		var middle: PackedScene = _theme(i).middle
		if middle:
			assert_lte(_box(middle).end.y, 0.06, "%s: alguém tropeça" % _theme(i).title)


func test_equipamento_da_parede_nao_entra_na_sala() -> void:
	for i: int in Shape.all_layouts().size():
		for scene: PackedScene in _theme(i).gear:
			var box: AABB = _box(scene)
			var name: String = scene.resource_path.get_file()
			assert_lte(box.end.z, 0.5, name + " fica no caminho")
			assert_lte(box.end.y, WallShape.FULL, name + " passa da parede")
			assert_lte(box.size.x, WallRun.BAY, name + " não cabe no vão")


func test_nenhuma_cor_da_luta_na_sala() -> void:
	var wrong: String = ""
	for i: int in Shape.all_layouts().size():
		if _is_reserved(_theme(i).tone):
			wrong += "\nluz de %s" % _theme(i).title
	var looked: int = 0
	for file: String in ResourceLoader.list_directory(SURFACES):
		if not file.ends_with(".tres"):
			continue
		var mat: Material = load(SURFACES + file)
		var colors: Array[Color] = []
		if mat is ShaderMaterial:
			for param: Dictionary in (mat as ShaderMaterial).shader.get_shader_uniform_list():
				var name: String = param["name"]
				# A carne do terceiro andar é do monstro, não da sala.
				if param["type"] == TYPE_COLOR and name != "flesh_color":
					var value: Variant = (mat as ShaderMaterial).get_shader_parameter(name)
					if value is Color:
						colors.append(value)
		elif mat is StandardMaterial3D:
			colors.append((mat as StandardMaterial3D).albedo_color)
		for color: Color in colors:
			looked += 1
			if _is_reserved(color):
				wrong += "\n%s %s" % [file, color]
	assert_gt(looked, 10, "leu as cores dos materiais")
	assert_eq(wrong, "", "cor da luta na sala")


## A cor da luz diz em que sala se está: forte o bastante para aparecer no chão cinza e nunca
## repetida em outro tipo de sala. Só a entrada é branca.
func test_cada_sala_tem_a_sua_cor_de_luz() -> void:
	var seen: Dictionary[Color, String] = {}
	for i: int in Shape.all_layouts().size():
		var theme: RoomTheme = _theme(i)
		if theme == _rooms.start:
			continue
		assert_gt(theme.tone.s, 0.15, "%s quase branca" % theme.title)
		var other: String = seen.get(theme.tone, theme.title)
		assert_eq(other, theme.title, "mesma cor de luz")
		seen[theme.tone] = theme.title


func test_a_conta_de_cor_reservada_reconhece_as_da_luta() -> void:
	for color: Color in RESERVED:
		assert_true(_is_reserved(color), str(color))
	assert_false(_is_reserved(Color(1.0, 0.78, 0.52)), "âmbar da amostra aprovada")
	assert_false(_is_reserved(Color(0.5, 0.5, 0.52)), "cinza")


## Mesmo matiz de uma cor da luta e forte o bastante para ela ser reconhecida.
func _is_reserved(color: Color) -> bool:
	for mark: Color in RESERVED:
		var gap: float = absf(color.h - mark.h)
		if minf(gap, 1.0 - gap) < 0.035 and color.s > minf(mark.s, 0.5) * 0.75:
			return true
	return false


func _theme(i: int) -> RoomTheme:
	return Paint.theme_of(_rooms, i)


func _tiles(key: String) -> Vector2:
	if key.begins_with("#"):
		return Vector2(int(key[1]), int(key[3]))
	if key.begins_with("c"):
		return Vector2(int(key[1]), 1)
	return SIZES[key]


func _box(scene: PackedScene) -> AABB:
	var root: Node3D = autofree(scene.instantiate())
	var all: AABB = AABB()
	var first: bool = true
	for node: Node in [root] + root.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		if mesh == null:
			continue
		var place: Transform3D = Transform3D.IDENTITY
		var at: Node = mesh
		while at != root.get_parent() and at is Node3D:
			place = (at as Node3D).transform * place
			at = at.get_parent()
		var box: AABB = place * mesh.get_aabb()
		all = box if first else all.merge(box)
		first = false
	return all


## No sorteio de verdade, e não só na lista: um andar tem salas de vários tipos.
func test_um_andar_sorteado_mostra_salas_diferentes() -> void:
	var data: FloorData = load("res://data/floor_1.tres")
	for number: int in 12:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = number
		var plan: FloorPlan = FloorPlan.make(
			rng, 11, [&"marks", &"radio"] as Array[StringName], true
		)
		var titles: Dictionary[String, int] = {}
		for room: FloorRoom in plan.rooms.values():
			if room.kind == FloorRoom.Kind.ROOM:
				var title: String = data.rooms.theme_of(room).title
				titles[title] = titles.get(title, 0) + 1
		assert_eq(titles.values().max(), 1, "semente %d: %s" % [number, titles])
