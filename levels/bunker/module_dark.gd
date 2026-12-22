class_name ModuleDark
extends Node3D
## Sala no escuro: só com o 3 por perto dá para enxergar dentro dela. Ele religa a luz.

const HOLD: float = 280.0
const BLIND: float = 0.94
const SENSED: float = 0.45

var _director: BunkerDirector
var _cell: Vector2i
var _dark: StandardMaterial3D = GasFx.material(Color(0.01, 0.01, 0.02, BLIND))
var _lit: bool = false


func setup(director: BunkerDirector, cell: Vector2i) -> void:
	_director = director
	_cell = cell


func _ready() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(FloorMap.CELL - 0.2, FloorMap.WALL_HEIGHT + 0.6, FloorMap.CELL - 0.2)
	box.material = _dark
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.position = FloorMap.center_of(_cell) + Vector3.UP * box.size.y * 0.5
	node.top_level = true
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	var station: Station = Station.new().setup(_director.squad, 3, HOLD)
	station.done.connect(_light_up)
	add_child(station)


func _physics_process(_delta: float) -> void:
	var wanted: float = BLIND
	if _lit:
		wanted = 0.0
	else:
		for agent: AgentCube in _director.squad.standing():
			if agent.number() == 3 and FloorMap.cell_of(agent.global_position) == _cell:
				wanted = SENSED
	_dark.albedo_color.a = move_toward(_dark.albedo_color.a, wanted, 0.02)
	if _lit and _dark.albedo_color.a <= 0.0:
		queue_free()


func _light_up() -> void:
	_lit = true
