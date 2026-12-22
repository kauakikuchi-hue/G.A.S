class_name MuzzleFlash
extends MeshInstance3D
## Clarão na boca do cano: uma estrela que dura três quadros e uma luz curta.

const FRAMES: int = 3
const LENGTH: float = 0.34
const WIDTH: float = 0.1
const COLOR: Color = Color(1.0, 0.82, 0.38)

static var _star: ArrayMesh

var _left: int = FRAMES
var _light: OmniLight3D = OmniLight3D.new()


func _ready() -> void:
	if _star == null:
		_star = _build_star()
	mesh = _star
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotation.z = float(Engine.get_process_frames() % 7)
	_light.light_color = COLOR
	_light.light_energy = 2.5
	_light.omni_range = 3.0
	add_child(_light)


func _physics_process(_delta: float) -> void:
	_left -= 1
	if _left <= 0:
		queue_free()
		return
	scale = Vector3.ONE * float(_left) / FRAMES
	_light.light_energy *= 0.5


## Quatro pontas para a frente e quatro para os lados.
static func _build_star() -> ArrayMesh:
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 4:
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.BACK, i * PI * 0.5)
		var next: Vector3 = side.rotated(Vector3.BACK, PI * 0.5)
		for point: Vector3 in [
			side * WIDTH * 0.5,
			next * WIDTH * 0.5,
			Vector3.FORWARD * LENGTH,
			side * WIDTH * 1.6 + Vector3.FORWARD * 0.08,
			Vector3.ZERO,
			next * WIDTH * 0.4 + Vector3.FORWARD * 0.1,
		]:
			tool.add_vertex(point)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = COLOR
	tool.set_material(mat)
	return tool.commit()
