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
const WATER: Shader = preload("res://levels/bunker/bunker_water.gdshader")
const FACTORY: String = "res://third_party/kenney_factory/"
const STATION: String = "res://third_party/kenney_space_station/"
## Letras do desenho que são objetos.
const PROPS: String = "ckmb"

## A altura da água no chão agora, venha de onde vier.
var water_level: float = 0.0
var plan: FloorPlan
var data: FloorData
var grid: PathGrid
var doors: Array[FloorDoor] = []
var look: FloorLook
## Água cobrindo o andar inteiro.
var water: ShaderMaterial = ShaderMaterial.new()

var _rooms: Dictionary[Vector2i, Node3D] = {}
var _open: Dictionary[Vector2i, bool] = {}
## A sala de quem joga, e se o mapa inteiro está à mostra.
var _middle: Vector2i = Vector2i.ZERO
var _revealed: bool = false
var _waters: Array[MeshInstance3D] = []
var _ripples: WaterRipples
var _body: StaticBody3D = StaticBody3D.new()


static func cell_of(spot: Vector3) -> Vector2i:
	return Vector2i(floori(spot.x / CELL), floori(spot.z / CELL))


static func center_of(cell: Vector2i) -> Vector3:
	return Vector3((cell.x + 0.5) * CELL, 0.0, (cell.y + 0.5) * CELL)


## A letra do desenho neste quadrado, já com a parede de fora e as portas.
static func letter_at(of: FloorPlan, room: FloorRoom, x: int, y: int) -> String:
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
	return "." if of.link_between(room.cell, room.cell + side) else "#"


## 1 onde há parede, linha por linha.
static func wall_mask(of: FloorPlan, room: FloorRoom) -> PackedByteArray:
	var mask: PackedByteArray = PackedByteArray()
	for y: int in CELL:
		for x: int in CELL:
			mask.append(int(letter_at(of, room, x, y) == "#"))
	return mask


## A máquina ocupa quatro quadrados; só o primeiro conta.
static func is_rest_of_machine(of: FloorPlan, room: FloorRoom, x: int, y: int) -> bool:
	if letter_at(of, room, x, y) != "m":
		return false
	return letter_at(of, room, x - 1, y) == "m" or letter_at(of, room, x, y - 1) == "m"


## Meio e giro de um objeto. A cama vai até o meio dos dois quadrados dela.
static func prop_place(
	of: FloorPlan, room: FloorRoom, x: int, y: int, letter: String
) -> Transform3D:
	var spot: Vector3 = PathGrid.center_of(room.cell * CELL + Vector2i(x, y))
	var yaw: float = 0.0
	if letter == "m":
		spot += Vector3(0.5, 0.0, 0.5)
	elif letter == "b":
		for side: Vector2i in FloorPlan.SIDES:
			if letter_at(of, room, x + side.x, y + side.y) == "x":
				spot += Vector3(side.x, 0.0, side.y) * 0.5
				yaw = atan2(-side.y, side.x)
	elif letter == "k" and y > CELL / 2:
		yaw = PI
	return Transform3D(Basis(Vector3.UP, yaw), spot)


func build(new_plan: FloorPlan, new_data: FloorData) -> void:
	plan = new_plan
	data = new_data
	grid = PathGrid.new(FloorPlan.GRID * CELL)
	water.shader = WATER
	water.set_shader_parameter("noise", FxNoise.swell())
	look = BunkerLook.new() if data.rooms else PlainLook.new()
	look.setup(data, plan)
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
	RoomPrizes.label_doors(self)
	room_opened.emit(cell)


func door_between(a: Vector2i, b: Vector2i) -> FloorDoor:
	for door: FloorDoor in doors:
		if door.link.joins(a) and door.link.joins(b):
			return door
	return null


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
	water_level = level
	for node: MeshInstance3D in _waters:
		node.visible = level > 0.0
		node.position.y = level
	# As ondas só existem enquanto há água.
	var moves: bool = level > 0.0 and data.rooms != null
	if moves and _ripples == null:
		_ripples = WaterRipples.new().setup(self, _waters)
		add_child(_ripples)
	elif not moves and _ripples:
		_ripples.queue_free()
		_ripples = null


## As portas abrem sozinhas para quem chega perto pelo lado certo. `guest` é quem anda com a equipe
## sem ser dela, como a testemunha.
func watch_doors(team: Array[AgentCube], guest: Node3D = null) -> void:
	var walkers: Array[Node3D] = []
	walkers.assign(team)
	if guest:
		walkers.append(guest)
	for door: FloorDoor in doors:
		if door.is_open():
			continue
		for agent: Node3D in walkers:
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
	_middle = cell
	for other: Vector2i in _rooms:
		var near: bool = _is_near(other)
		_rooms[other].visible = (near or _revealed) and _open.has(other)
		_rooms[other].process_mode = (
			Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED
		)


func open_cells() -> Array[Vector2i]:
	return _open.keys()


## Mostra de uma vez todas as salas já abertas, ande a equipe para onde andar. Desligado, volta a
## mostrar só o que está perto.
func reveal(on: bool) -> void:
	_revealed = on
	for cell: Vector2i in _open:
		_rooms[cell].visible = on or _is_near(cell)


func _is_near(cell: Vector2i) -> bool:
	return (cell - _middle).length_squared() <= 2


func _build_room(room: FloorRoom) -> void:
	var node: Node3D = Node3D.new()
	node.name = "Room_%d_%d" % [room.cell.x, room.cell.y]
	node.visible = false
	add_child(node)
	_rooms[room.cell] = node
	var origin: Vector2i = room.cell * CELL
	for y: int in CELL:
		for x: int in CELL:
			var letter: String = letter_at(plan, room, x, y)
			grid.set_solid(origin + Vector2i(x, y), RoomLayouts.is_solid(letter))
			if letter in PROPS or letter == "x":
				_block_prop(room, x, y, letter)
	var walls: PackedByteArray = wall_mask(plan, room)
	for rect: Rect2i in WallShape.blocks(walls, CELL, 1):
		var middle: Vector2 = Vector2(origin + rect.position) + rect.size * 0.5
		_solid_box(
			Vector3(middle.x, WALL_HEIGHT * 0.5, middle.y),
			Vector3(rect.size.x, WALL_HEIGHT, rect.size.y)
		)
	look.build_room(node, room, walls)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * CELL
	var pool: MeshInstance3D = MeshInstance3D.new()
	pool.mesh = plane
	pool.material_override = look.water_of(room, water)
	pool.position = center_of(room.cell) + Vector3.UP * 0.08
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.visible = false
	node.add_child(pool)
	_waters.append(pool)


## A colisão de um objeto: um pouco menor que os quadrados dele.
func _block_prop(room: FloorRoom, x: int, y: int, letter: String) -> void:
	if is_rest_of_machine(plan, room, x, y):
		return
	var wide: float = 1.0 - PROP_SLACK
	var tall: float = 0.6 if letter in "bx" else 1.1
	var spot: Vector3 = PathGrid.center_of(room.cell * CELL + Vector2i(x, y))
	if letter == "m":
		spot += Vector3(0.5, 0.0, 0.5)
		wide += 1.0
	_solid_box(spot + Vector3.UP * tall * 0.5, Vector3(wide, tall, wide))


func _build_door(link: FloorLink) -> void:
	var door: FloorDoor = FloorDoor.new()
	door.setup(link)
	look.build_door(door)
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


func _solid_box(middle: Vector3, size: Vector3) -> void:
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = box
	shape.position = middle
	_body.add_child(shape)
