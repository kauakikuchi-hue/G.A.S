class_name FloorMap
extends Node3D
## Um andar montado a partir do plano: paredes, objetos, portas e o mapa de caminhos.
## Só as salas já abertas aparecem, e só as vizinhas da equipe ficam ligadas.

signal room_opened(cell: Vector2i)

## Sala de 15 metros por dentro, mais a parede de cada lado.
const CELL: int = 17
const WALL_HEIGHT: float = 2.0
## O móvel ocupa um pouco menos que o quadrado dele: entre dois, passa um agente.
const PROP_SLACK: float = 0.24
const DOOR: Vector2i = Vector2i(7, 9)
const SOLID: Shader = preload("res://levels/bunker/bunker_solid.gdshader")
const FLOOR: Shader = preload("res://levels/bunker/bunker_floor.gdshader")
const WATER: Shader = preload("res://levels/bunker/bunker_water.gdshader")
const FACTORY: String = "res://third_party/kenney_factory/"
const STATION: String = "res://third_party/kenney_space_station/"
## Letra do desenho: modelos possíveis, escala e textura.
const PROPS: Dictionary[String, Array] = {
	"c": [[FACTORY + "box-large.glb", FACTORY + "box-wide.glb"], Vector3(0.9, 1.7, 0.95)],
	"k": [[STATION + "computer-wide.glb", STATION + "computer-system.glb"], Vector3(1.2, 1.8, 1.3)],
	"m": [[FACTORY + "machine-fortified.glb", FACTORY + "machine.glb"], Vector3(1.6, 1.2, 1.22)],
	"b": [[STATION + "bed-single-cover.glb"], Vector3(3.1, 3.0, 2.0)],
}

static var _noise: ImageTexture

var plan: FloorPlan
var data: FloorData
var grid: PathGrid
var doors: Array[FloorDoor] = []
## Água cobrindo o andar inteiro.
var water: ShaderMaterial = ShaderMaterial.new()

var _rooms: Dictionary[Vector2i, Node3D] = {}
var _open: Dictionary[Vector2i, bool] = {}
var _waters: Array[MeshInstance3D] = []
var _solids: Array[ShaderMaterial] = []
var _wall: ShaderMaterial
var _floor: ShaderMaterial
var _props: Dictionary[String, ShaderMaterial] = {}
var _body: StaticBody3D = StaticBody3D.new()


static func noise_texture() -> ImageTexture:
	if _noise == null:
		var source: FastNoiseLite = FastNoiseLite.new()
		source.seed = 5
		source.frequency = 0.02
		source.fractal_octaves = 4
		_noise = ImageTexture.create_from_image(source.get_seamless_image(256, 256))
	return _noise


static func cell_of(spot: Vector3) -> Vector2i:
	return Vector2i(floori(spot.x / CELL), floori(spot.z / CELL))


static func center_of(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)


func build(new_plan: FloorPlan, new_data: FloorData) -> void:
	plan = new_plan
	data = new_data
	grid = PathGrid.new(FloorPlan.GRID * CELL)
	_make_materials()
	_body.collision_layer = 1
	_body.collision_mask = 0
	add_child(_body)
	var size: Vector2 = Vector2(FloorPlan.GRID * CELL)
	_solid_box(Vector3(size.x * 0.5, -0.5, size.y * 0.5), Vector3(size.x, 1.0, size.y))
	for y: int in FloorPlan.GRID.y * CELL:
		for x: int in FloorPlan.GRID.x * CELL:
			grid.set_solid(Vector2i(x, y), true)
	for room: FloorRoom in plan.rooms.values():
		_build_room(room)
	grid.weigh_edges()
	for link: FloorLink in plan.links:
		_build_door(link)
	PathGrid.current = grid


func _exit_tree() -> void:
	if PathGrid.current == grid:
		PathGrid.current = null


func is_open(cell: Vector2i) -> bool:
	return _open.has(cell)


func room_node(cell: Vector2i) -> Node3D:
	return _rooms[cell]


## Posições de uma letra do desenho, no mundo.
func spots(cell: Vector2i, letter: String) -> Array[Vector3]:
	var found: Array[Vector3] = []
	var layout: PackedStringArray = plan.rooms[cell].layout
	for y: int in RoomLayouts.SIZE:
		for x: int in RoomLayouts.SIZE:
			if layout[y][x] == letter:
				found.append(PathGrid.center_of(cell * CELL + Vector2i(x + 1, y + 1)))
	return found


func open_room(cell: Vector2i) -> void:
	if _open.has(cell):
		return
	_open[cell] = true
	_rooms[cell].visible = true
	for door: FloorDoor in doors:
		if door.link.joins(cell):
			door.visible = true
	room_opened.emit(cell)


func door_between(a: Vector2i, b: Vector2i) -> FloorDoor:
	for door: FloorDoor in doors:
		if door.link.joins(a) and door.link.joins(b):
			return door
	return null


func wall_material() -> ShaderMaterial:
	return _wall


## Entulho: a porta não abre mais e o caminho da IA desvia.
func block(door: FloorDoor) -> void:
	door.link.kind = FloorLink.Kind.LOCKED
	door.refresh()
	_mark_door(door.link, true)


func unlock(door: FloorDoor) -> void:
	door.unlock()
	_mark_door(door.link, false)


## Fecha ou abre todas as portas de uma sala.
func seal_room(cell: Vector2i, on: bool) -> void:
	for door: FloorDoor in doors:
		if door.link.joins(cell):
			door.seal(on)
			_mark_door(door.link, on or door.link.kind != FloorLink.Kind.OPEN)


func set_water(level: float) -> void:
	for node: MeshInstance3D in _waters:
		node.visible = level > 0.0
		node.position.y = level


## As portas abrem sozinhas para quem chega perto pelo lado certo.
func watch_doors(team: Array[AgentCube]) -> void:
	for door: FloorDoor in doors:
		if door.is_open():
			continue
		for agent: AgentCube in team:
			var to: Vector3 = agent.global_position - door.global_position
			if Vector2(to.x, to.z).length() > FloorDoor.REACH:
				continue
			if door.lets_through(cell_of(agent.global_position)):
				door.open()
				_mark_door(door.link, false)
				open_room(door.link.from)
				open_room(door.link.to)
				break


## Liga só o que está perto de `cell`.
func focus(cell: Vector2i) -> void:
	for other: Vector2i in _rooms:
		var near: bool = (other - cell).length_squared() <= 2
		_rooms[other].visible = near and _open.has(other)
		_rooms[other].process_mode = (
			Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		)


## Recorta a parede entre a câmera e cada jogador.
func cut_walls(people: Array[AgentCube]) -> void:
	var spots: PackedVector3Array = PackedVector3Array()
	for agent: AgentCube in people:
		spots.append(agent.global_position)
	var count: int = spots.size()
	# O shader espera sempre os cinco lugares.
	spots.resize(Squad.SIZE)
	for mat: ShaderMaterial in _solids:
		mat.set_shader_parameter("agent_pos", spots)
		mat.set_shader_parameter("agent_count", count)


func _make_materials() -> void:
	_wall = _solid_material("")
	_floor = ShaderMaterial.new()
	_floor.shader = FLOOR
	_floor.set_shader_parameter("color_a", data.floor_a)
	_floor.set_shader_parameter("color_b", data.floor_b)
	_floor.set_shader_parameter("seam_color", data.seam)
	_paint(_floor)
	water.shader = WATER
	water.set_shader_parameter("noise", noise_texture())
	for kit: String in [FACTORY, STATION]:
		_props[kit] = _solid_material(kit + "Textures/colormap.png")


func _solid_material(texture: String) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SOLID
	mat.set_shader_parameter("color", data.wall)
	mat.set_shader_parameter("top_color", data.wall_top)
	mat.set_shader_parameter("band_color", data.band)
	_paint(mat)
	if not texture.is_empty():
		mat.set_shader_parameter("textured", 1.0)
		mat.set_shader_parameter("colormap", load(texture))
		mat.set_shader_parameter("flesh", data.flesh * 0.6)
	_solids.append(mat)
	return mat


func _paint(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("grime", data.grime)
	mat.set_shader_parameter("flesh", data.flesh)
	mat.set_shader_parameter("flesh_color", data.flesh_color)
	mat.set_shader_parameter("noise", noise_texture())


func _build_room(room: FloorRoom) -> void:
	var node: Node3D = Node3D.new()
	node.name = "Room_%d_%d" % [room.cell.x, room.cell.y]
	node.visible = false
	add_child(node)
	_rooms[room.cell] = node
	var origin: Vector2i = room.cell * CELL
	var walls: PackedByteArray = PackedByteArray()
	walls.resize(CELL * CELL)
	for y: int in CELL:
		for x: int in CELL:
			var letter: String = _letter(room, x, y)
			grid.set_solid(origin + Vector2i(x, y), RoomLayouts.is_solid(letter))
			walls[y * CELL + x] = int(letter == "#")
			if PROPS.has(letter):
				_add_prop(node, room, x, y, letter)
			elif letter == "x":
				_solid_box(
					PathGrid.center_of(origin + Vector2i(x, y)) + Vector3.UP * 0.3,
					Vector3(1.0 - PROP_SLACK, 0.6, 1.0 - PROP_SLACK)
				)
	_add_walls(node, walls, origin)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * CELL
	_flat(node, plane, _floor, room.cell, 0.0)
	var pool: MeshInstance3D = _flat(node, plane, water, room.cell, 0.08)
	pool.visible = false
	_waters.append(pool)


## A letra do desenho neste ponto, já com a parede de fora e as portas.
func _letter(room: FloorRoom, x: int, y: int) -> String:
	if x > 0 and y > 0 and x < CELL - 1 and y < CELL - 1:
		return room.layout[y - 1][x - 1]
	var side: Vector2i = Vector2i.ZERO
	if x == 0 or x == CELL - 1:
		side = Vector2i.LEFT if x == 0 else Vector2i.RIGHT
		if y < DOOR.x or y > DOOR.y:
			return "#"
	else:
		side = Vector2i.UP if y == 0 else Vector2i.DOWN
		if x < DOOR.x or x > DOOR.y:
			return "#"
	return "." if plan.link_between(room.cell, room.cell + side) else "#"


## Junta as paredes em blocos compridos: menos peças para desenhar e para colidir.
func _add_walls(node: Node3D, walls: PackedByteArray, origin: Vector2i) -> void:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y: int in CELL:
		for x: int in CELL:
			if walls[y * CELL + x] == 0:
				continue
			var wide: int = 1
			while x + wide < CELL and walls[y * CELL + x + wide] == 1:
				wide += 1
			var tall: int = 1
			while y + tall < CELL and _row_full(walls, x, y + tall, wide):
				tall += 1
			for ty: int in tall:
				for tx: int in wide:
					walls[(y + ty) * CELL + x + tx] = 0
			var size: Vector3 = Vector3(wide, WALL_HEIGHT, tall)
			var middle: Vector3 = Vector3(
				origin.x + x + wide * 0.5, WALL_HEIGHT * 0.5, origin.y + y + tall * 0.5
			)
			var box: BoxMesh = BoxMesh.new()
			box.size = size
			tool.append_from(box, 0, Transform3D(Basis.IDENTITY, middle))
			_solid_box(middle, size)
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = tool.commit()
	part.material_override = _wall
	node.add_child(part)


func _row_full(walls: PackedByteArray, x: int, y: int, wide: int) -> bool:
	for i: int in wide:
		if walls[y * CELL + x + i] == 0:
			return false
	return true


func _add_prop(node: Node3D, room: FloorRoom, x: int, y: int, letter: String) -> void:
	var origin: Vector2i = room.cell * CELL
	var spot: Vector3 = PathGrid.center_of(origin + Vector2i(x, y))
	var wide: float = 1.0 - PROP_SLACK
	var tall: float = 0.6 if letter == "b" else 1.1
	var yaw: float = 0.0
	if letter == "m":
		# A máquina ocupa quatro quadrados; só o primeiro desenha.
		if _letter(room, x - 1, y) == "m" or _letter(room, x, y - 1) == "m":
			return
		spot += Vector3(0.5, 0.0, 0.5)
		wide += 1.0
	elif letter == "b":
		for side: Vector2i in FloorPlan.SIDES:
			if _letter(room, x + side.x, y + side.y) == "x":
				spot += Vector3(side.x, 0.0, side.y) * 0.5
				yaw = atan2(-side.y, side.x)
	elif letter == "k" and y > CELL / 2:
		yaw = PI
	var box_at: Vector3 = PathGrid.center_of(origin + Vector2i(x, y)) if letter == "b" else spot
	_solid_box(box_at + Vector3.UP * tall * 0.5, Vector3(wide, tall, wide))
	var models: Array = PROPS[letter][0]
	var path: String = models[(x * 7 + y * 3) % models.size()]
	var prop: Node3D = (load(path) as PackedScene).instantiate()
	prop.position = spot
	prop.rotation.y = yaw
	prop.scale = PROPS[letter][1]
	node.add_child(prop)
	var kit: String = FACTORY if path.begins_with(FACTORY) else STATION
	dress(prop, kit)


## Pinta um modelo do Kenney com as cores do andar.
func dress(prop: Node3D, kit: String) -> void:
	for child: Node in [prop] + prop.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = child as MeshInstance3D
		if mesh:
			mesh.material_override = _props[kit]


func _build_door(link: FloorLink) -> void:
	var door: FloorDoor = FloorDoor.new()
	door.setup(link, _wall)
	door.position = (center_of(link.from) + center_of(link.to)) * 0.5
	if link.from.y == link.to.y:
		door.rotation.y = PI * 0.5
	# Porta de sala que ninguém viu ainda não aparece solta no escuro.
	door.visible = false
	add_child(door)
	doors.append(door)
	if link.kind != FloorLink.Kind.OPEN:
		_mark_door(link, true)


## O caminho não passa por porta que a IA não abre.
func _mark_door(link: FloorLink, closed: bool) -> void:
	var middle: Vector3 = (center_of(link.from) + center_of(link.to)) * 0.5
	var across: Vector3 = Vector3.BACK if link.from.y == link.to.y else Vector3.RIGHT
	var along: Vector3 = Vector3.RIGHT if link.from.y == link.to.y else Vector3.BACK
	for i: int in range(-1, 2):
		for side: float in [-0.5, 0.5]:
			grid.set_solid(PathGrid.tile_of(middle + across * i + along * side), closed)


func _flat(
	node: Node3D, mesh: Mesh, mat: Material, cell: Vector2i, height: float
) -> MeshInstance3D:
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = center_of(cell) + Vector3.UP * height
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(part)
	return part


func _solid_box(middle: Vector3, size: Vector3) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = middle
	_body.add_child(shape)
