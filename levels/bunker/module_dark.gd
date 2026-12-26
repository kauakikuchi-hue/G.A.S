class_name ModuleDark
extends TeamModule
## Sala no escuro: só com o 3 por perto dá para enxergar dentro dela. Ele religa a luz.

const KIND: WorkKind = preload("res://data/work/luz.tres")
const BLIND: float = 0.94
const SENSED: float = 0.45

var _dark: StandardMaterial3D = GasFx.material(Color(0.01, 0.01, 0.02, BLIND))
var _lit: bool = false


func crate_spots() -> Array[Vector3]:
	return [global_position + Vector3.LEFT * 2.0, global_position + Vector3.RIGHT * 2.0]


func _ready() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(FloorMap.CELL - 0.2, FloorMap.WALL_HEIGHT + 0.6, FloorMap.CELL - 0.2)
	box.material = _dark
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = box
	node.position = FloorMap.center_of(cell) + Vector3.UP * box.size.y * 0.5
	node.top_level = true
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_add_station(KIND).done.connect(_light_up)


func _physics_process(_delta: float) -> void:
	var wanted: float = SENSED if _is_here(3) else BLIND
	if _lit:
		wanted = 0.0
	_dark.albedo_color.a = move_toward(_dark.albedo_color.a, wanted, 0.02)
	if _lit and _dark.albedo_color.a <= 0.0:
		queue_free()


func _light_up() -> void:
	_lit = true
