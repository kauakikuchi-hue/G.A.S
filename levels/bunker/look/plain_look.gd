class_name PlainLook
extends FloorLook
## O desenho antigo, ainda usado pelo laboratório e pelo metrô: parede inteira em volta de tudo, que
## some em pontilhado na frente do agente, e um modelo do Kenney por objeto.

const SOLID: Shader = preload("res://levels/bunker/bunker_solid.gdshader")
const FLOOR: Shader = preload("res://levels/bunker/bunker_floor.gdshader")
const GROUND: Texture2D = preload("res://levels/surface/piso.jpg")
const MEAT: Texture2D = preload("res://levels/surface/carne.jpg")
const BOX: String = "res://third_party/kenney_factory/box-%s.glb"
const MACHINE: String = "res://third_party/kenney_factory/%s.glb"
const CONSOLE: String = "res://third_party/kenney_space_station/%s.glb"
## Letra do desenho: modelos possíveis e escala.
const PROPS: Dictionary[String, Array] = {
	"c": [[BOX % "large", BOX % "wide"], Vector3(0.9, 1.7, 0.95)],
	"k": [[CONSOLE % "computer-wide", CONSOLE % "computer-system"], Vector3(1.2, 1.8, 1.3)],
	"m": [[MACHINE % "machine-fortified", MACHINE % "machine"], Vector3(1.6, 1.2, 1.22)],
	"b": [[CONSOLE % "bed-single-cover"], Vector3(3.1, 3.0, 2.0)],
}

var _solids: Array[ShaderMaterial] = []
var _wall: ShaderMaterial
var _floor: ShaderMaterial
var _props: Dictionary[String, ShaderMaterial] = {}


func build_room(node: Node3D, room: FloorRoom, walls: PackedByteArray) -> void:
	var origin: Vector2i = room.cell * FloorMap.CELL
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for rect: Rect2i in WallShape.blocks(walls, FloorMap.CELL, 1):
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(rect.size.x, FloorMap.WALL_HEIGHT, rect.size.y)
		var middle: Vector2 = Vector2(origin + rect.position) + rect.size * 0.5
		var at: Vector3 = Vector3(middle.x, FloorMap.WALL_HEIGHT * 0.5, middle.y)
		tool.append_from(box, 0, Transform3D(Basis.IDENTITY, at))
	var part: MeshInstance3D = MeshInstance3D.new()
	part.mesh = tool.commit()
	part.material_override = _wall
	node.add_child(part)
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * FloorMap.CELL
	var ground: MeshInstance3D = MeshInstance3D.new()
	ground.mesh = plane
	ground.material_override = _floor
	ground.position = FloorMap.center_of(room.cell)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(ground)
	for y: int in FloorMap.CELL:
		for x: int in FloorMap.CELL:
			var letter: String = FloorMap.letter_at(plan, room, x, y)
			if PROPS.has(letter) and not FloorMap.is_rest_of_machine(plan, room, x, y):
				_add_prop(node, room, x, y, letter)


func build_door(door: FloorDoor) -> void:
	for side: float in [-1.0, 1.0]:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(FloorDoor.WIDTH * 0.5 - 0.03, FloorDoor.HEIGHT, 0.36)
		mesh.material = _wall
		door.add_leaf(mesh, Vector3(side * FloorDoor.WIDTH * 0.25, FloorDoor.HEIGHT * 0.5, 0.0))
	var strip: BoxMesh = BoxMesh.new()
	strip.size = Vector3(FloorDoor.WIDTH * 0.8, 0.1, 0.42)
	strip.material = door.light
	door.add_leaf(strip, Vector3(0.0, FloorDoor.HEIGHT * 0.72, 0.0))


## Recorta a parede entre a câmera e cada jogador.
func follow(people: Array[AgentCube], _viewed: AgentCube) -> void:
	var spots: PackedVector3Array = PackedVector3Array()
	for agent: AgentCube in people:
		spots.append(agent.global_position)
	var count: int = spots.size()
	# O shader espera sempre os cinco lugares.
	spots.resize(Squad.SIZE)
	for mat: ShaderMaterial in _solids:
		mat.set_shader_parameter("agent_pos", spots)
		mat.set_shader_parameter("agent_count", count)


func _prepare() -> void:
	_wall = _solid_material("")
	_floor = ShaderMaterial.new()
	_floor.shader = FLOOR
	_floor.set_shader_parameter("color_a", data.floor_a)
	_floor.set_shader_parameter("color_b", data.floor_b)
	_floor.set_shader_parameter("seam_color", data.seam)
	_floor.set_shader_parameter("skin", GROUND)
	_paint(_floor)
	for kit: String in [FloorMap.FACTORY, FloorMap.STATION]:
		_props[kit] = _solid_material(kit + "Textures/colormap.png")


func _solid_material(texture: String) -> ShaderMaterial:
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = SOLID
	mat.set_shader_parameter("color", data.wall)
	mat.set_shader_parameter("top_color", data.wall_top)
	mat.set_shader_parameter("band_color", data.band)
	mat.set_shader_parameter("skin", data.skin)
	mat.set_shader_parameter("top_skin", GROUND)
	mat.set_shader_parameter("skin_size", data.skin_size)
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
	mat.set_shader_parameter("flesh_skin", MEAT)
	mat.set_shader_parameter("noise", FxNoise.cloud())


func _add_prop(node: Node3D, room: FloorRoom, x: int, y: int, letter: String) -> void:
	var place: Transform3D = FloorMap.prop_place(plan, room, x, y, letter)
	var models: Array = PROPS[letter][0]
	var path: String = models[(x * 7 + y * 3) % models.size()]
	var prop: Node3D = (load(path) as PackedScene).instantiate()
	prop.transform = place.scaled_local(PROPS[letter][1] as Vector3)
	node.add_child(prop)
	var kit: String = FloorMap.FACTORY if path.begins_with(FloorMap.FACTORY) else FloorMap.STATION
	for child: Node in [prop] + prop.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = child as MeshInstance3D
		if mesh:
			mesh.material_override = _props[kit]
