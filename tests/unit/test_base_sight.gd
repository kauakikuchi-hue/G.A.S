extends GutTest
## Quem anda pela base nunca some: em todo ponto do chão, parte do corpo aparece para a câmera do
## jogo. As peças que furam na frente do agente (`WallCut`) não contam como tampa.

const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const SURFACES: String = "res://levels/surface/bunker/"
## O passo da malha do chão, e o do mapa de peças na tela.
const STEP: float = 0.3
const CELL: float = 0.5
## Alturas e lados do corpo de onde sai um raio até a câmera.
const HEIGHTS: Array[float] = [0.35, 0.75, 1.15]
const SIDES: Array[float] = [-0.25, 0.0, 0.25]
## Um raio nasce fora do corpo, senão conta o móvel em que o agente encosta.
const SKIN: float = 0.45
## Peça mais baixa que isto não esconde ninguém.
const LOW: float = 0.4
## De nove raios, quantos podem bater numa peça.
const MOST: int = 6

var _solids: Array[TriangleMesh] = []
var _names: PackedStringArray = []
## A porta de cada folha, ou nada; com alguém no vão a folha está recolhida.
var _doors: Array[BaseDoor] = []
var _slides: PackedVector3Array = []
var _seen_at: Dictionary[Vector2i, PackedInt32Array] = {}
var _view: Transform3D


func test_tudo_que_fura_recebe_o_lugar_dos_agentes() -> void:
	var cutting: Array[String] = []
	for file: String in DirAccess.get_files_at(SURFACES):
		if file.get_extension() != "tres":
			continue
		var mat: ShaderMaterial = load(SURFACES + file) as ShaderMaterial
		var cut: Variant = mat.get_shader_parameter("cut") if mat else null
		if cut != null and float(cut) > 0.5:
			cutting.append(file)
			assert_true(mat in WallCut.MATERIALS, "%s nunca fura: falta em WallCut" % file)
	assert_eq(cutting.size(), WallCut.MATERIALS.size(), "na lista so entra quem fura")


func test_ninguem_some_atras_de_uma_peca() -> void:
	var lobby: Lobby = LOBBY.instantiate() as Lobby
	add_child_autofree(lobby)
	var base: HomeBase = lobby.get_node("Base") as HomeBase
	await wait_physics_frames(3)
	var eye: Vector3 = IsoCamera.compute_offset(35.0, 45.0, 1.0).normalized()
	_view = Transform3D(Basis.looking_at(-eye, Vector3.UP), Vector3.ZERO).affine_inverse()
	for node: Node in base.find_children("*", "MeshInstance3D", true, false):
		_take(node as MeshInstance3D, base)
	var side: Vector3 = eye.cross(Vector3.UP).normalized()
	var floor_points: PackedVector3Array = _walk(base, lobby.get_node("Player") as AgentCube)
	assert_gt(floor_points.size(), 2000, "a base inteira foi percorrida")
	var lost: Dictionary[String, Vector3] = {}
	for feet: Vector3 in floor_points:
		var hits: int = 0
		var last: String = ""
		for up: float in HEIGHTS:
			for off: float in SIDES:
				var who: String = _cover(feet + Vector3.UP * up + side * off, eye, feet)
				if who != "":
					hits += 1
					last = who
		if hits > MOST:
			lost[last] = feet
	assert_eq(lost.size(), 0, "o agente some atras de: %s" % lost)


## Guarda os triângulos de cada peça alta que não fura, e em que pedaços da tela ela cai.
func _take(node: MeshInstance3D, base: HomeBase) -> void:
	var door: BaseDoor = node.get_parent().get_parent() as BaseDoor
	for i: int in node.mesh.get_surface_count():
		var mat: ShaderMaterial = node.get_active_material(i) as ShaderMaterial
		if mat and mat in WallCut.MATERIALS:
			continue
		var arrays: Array = node.mesh.surface_get_arrays(i)
		var points: PackedVector3Array = node.global_transform * (arrays[0] as PackedVector3Array)
		var faces: PackedVector3Array = []
		var tall: float = 0.0
		for k: int in arrays[Mesh.ARRAY_INDEX] as PackedInt32Array:
			faces.append(points[k])
			tall = maxf(tall, points[k].y)
		if tall < LOW:
			continue
		var area: Rect2 = Rect2(_on_screen(faces[0]), Vector2.ZERO)
		for at: Vector3 in faces:
			area = area.expand(_on_screen(at))
		var solid: TriangleMesh = TriangleMesh.new()
		solid.create_from_faces(faces)
		_solids.append(solid)
		_names.append(str(base.get_path_to(node)))
		_doors.append(door)
		var way: float = 0.0
		if door:
			area = area.grow(door.slide)
			way = -door.slide if node.get_parent().name == &"Left" else door.slide
		_slides.append(door.global_basis.x * way if door else Vector3.ZERO)
		var from: Vector2i = Vector2i((area.position / CELL).floor())
		var to: Vector2i = Vector2i((area.end / CELL).floor())
		for x: int in range(from.x, to.x + 1):
			for y: int in range(from.y, to.y + 1):
				var list: PackedInt32Array = _seen_at.get(Vector2i(x, y), PackedInt32Array())
				list.append(_solids.size() - 1)
				_seen_at[Vector2i(x, y)] = list


func _on_screen(at: Vector3) -> Vector2:
	var seen: Vector3 = _view * at
	return Vector2(seen.x, seen.y)


## A peça entre este ponto do corpo e a câmera, ou vazio.
func _cover(from: Vector3, eye: Vector3, feet: Vector3) -> String:
	var cell: Vector2i = Vector2i((_on_screen(from) / CELL).floor())
	for id: int in _seen_at.get(cell, PackedInt32Array()):
		var door: BaseDoor = _doors[id]
		var open: bool = door != null and feet.distance_to(door.global_position) < door.reach
		var start: Vector3 = from + eye * SKIN - (_slides[id] if open else Vector3.ZERO)
		if not _solids[id].intersect_ray(start, eye).is_empty():
			return _names[id]
	return ""


## Todo o chão a que o corpo chega andando, como água.
func _walk(base: HomeBase, player: AgentCube) -> PackedVector3Array:
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = Vector3(0.84, 0.86, 0.84)
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.exclude = [player.get_rid()]
	var space: PhysicsDirectSpaceState3D = base.get_world_3d().direct_space_state
	var start: Vector3 = player.global_position
	var found: PackedVector3Array = [start]
	var known: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty() and known.size() < 40000:
		var cell: Vector2i = queue.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + way
			var at: Vector3 = start + Vector3(next.x, 0.0, next.y) * STEP
			query.transform = Transform3D(Basis(), at + Vector3.UP * 0.48)
			if known.has(next) or not space.intersect_shape(query, 1).is_empty():
				continue
			known[next] = true
			queue.append(next)
			found.append(at)
	return found
