class_name BunkerLook
extends FloorLook
## As salas do bunker por tema. A parede do fundo só fica inteira na sala do agente desta tela;
## nas outras ela desce, como as portas, para não cobrir quem está encostado na divisa.

const HOME: String = "res://levels/bunker/surface/"
## Materiais que sujam e criam carne junto com o andar.
const AGED: Array[ShaderMaterial] = [
	preload(HOME + "parede.tres"),
	preload(HOME + "peca.tres"),
	preload(HOME + "peca_caixa.tres"),
	preload(HOME + "peca_cano.tres"),
]
const WALL: ShaderMaterial = preload(HOME + "parede.tres")
const STEEL: ShaderMaterial = preload(HOME + "aco_sala.tres")
const SHUTTER: ShaderMaterial = preload(HOME + "persiana_sala.tres")
## As telas acesas em cima dos móveis: um material só para o andar.
const SCREEN: ShaderMaterial = preload(HOME + "tela_sala.tres")
const SCREEN_POWER: float = 0.6
## Quanto a pessoa entra na sala vizinha antes de a parede trocar: parado no vão, nada pisca.
const STEP_IN: float = 0.5

var _rooms: Dictionary[Vector2i, RoomLook] = {}
## Porta e a sala de quem ela é o fundo.
var _doors: Dictionary[FloorDoor, Vector2i] = {}
var _here: Vector2i = Vector2i(-9, -9)


func build_room(node: Node3D, room: FloorRoom, walls: PackedByteArray) -> void:
	var view: RoomLook = RoomLook.new()
	view.build(data, plan, room, walls)
	node.add_child(view)
	_rooms[room.cell] = view


func build_door(door: FloorDoor) -> void:
	_doors[door] = door.link.from.max(door.link.to)
	var leaf: float = FloorDoor.HEIGHT
	door.add_leaf(_box(Vector3(3.0, leaf, 0.12), SHUTTER), Vector3(0.0, leaf * 0.5, 0.22))
	# Vista da outra sala a folha está cortada: o aviso fica na beirada de cima.
	door.add_leaf(_box(Vector3(2.6, 0.03, 0.16), door.light), Vector3(0.0, leaf + 0.01, 0.22))
	for side: float in [-1.4, 1.4]:
		door.add_frame(_part(Vector3(0.24, 2.12, 0.92), Vector3(side, 1.06, 0.62)))
	door.add_frame(_part(Vector3(3.04, 0.26, 0.92), Vector3(0.0, 2.0, 0.62)))
	var sign_light: MeshInstance3D = _part(Vector3(1.3, 0.07, 0.03), Vector3(0.0, 2.0, 1.09))
	sign_light.material_override = door.light
	door.add_frame(sign_light)
	door.add_lamp(RoomLook.lamp(Color.WHITE, 1.1, 3.6), Vector3(0.0, 1.85, 1.75))


func water_of(room: FloorRoom, _shared: ShaderMaterial) -> ShaderMaterial:
	return _rooms[room.cell].water()


## Desce junto com a parede.
func hang(node: Node3D, room: FloorRoom, _holder: Node3D) -> void:
	node.transform = _spot_on_wall(room)
	_rooms[room.cell].fittings.add_child(node)


func follow(_people: Array[AgentCube], viewed: AgentCube) -> void:
	var sudden: bool = not _rooms.has(_here)
	if viewed:
		_here = next_room(_here, viewed.global_position)
	for cell: Vector2i in _rooms:
		_rooms[cell].raise(cell == _here, sudden)
	for door: FloorDoor in _doors:
		door.set_raised(_rooms[_doors[door]].raised)


## A sala que fica com a parede inteira, sabendo qual era e onde a pessoa está agora.
func next_room(now: Vector2i, spot: Vector3) -> Vector2i:
	var cell: Vector2i = FloorMap.cell_of(spot)
	if cell == now or not _rooms.has(cell):
		return now
	var from: Vector3 = (spot - FloorMap.center_of(cell)).abs()
	var inside: bool = maxf(from.x, from.z) < FloorMap.CELL * 0.5 - STEP_IN
	return cell if inside or not _rooms.has(now) else now


func set_power(on: bool) -> void:
	SCREEN.set_shader_parameter("power", SCREEN_POWER if on else 0.0)
	for view: RoomLook in _rooms.values():
		view.set_power(on)
	for door: FloorDoor in _doors:
		door.set_power(on)


func _prepare() -> void:
	SCREEN.set_shader_parameter("power", SCREEN_POWER)
	for mat: ShaderMaterial in AGED:
		_age(mat)


func _age(mat: ShaderMaterial) -> void:
	mat.set_shader_parameter("grime", data.grime)
	mat.set_shader_parameter("flesh", data.flesh)
	mat.set_shader_parameter("flesh_color", data.flesh_color)
	mat.set_shader_parameter("noise", FxNoise.cloud())


func _part(size: Vector3, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = _box(size, STEEL)
	node.position = at
	return node


func _box(size: Vector3, mat: Material) -> BoxMesh:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	mesh.material = mat
	return mesh
