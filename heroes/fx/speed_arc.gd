class_name SpeedArc
extends MeshInstance3D
## Um fio de raio no caminho do velocista: quebrado, refeito a cada poucos quadros e curto.

const SECONDS: float = 0.3
const REDRAW: float = 0.045
const STEP: float = 0.7
const WIDTH: float = 0.07

var from: Vector3 = Vector3.ZERO
var to: Vector3 = Vector3.ZERO
var color: Color = Color.WHITE
var shift: int = 0

var _age: float = 0.0
var _next: float = 0.0


func _ready() -> void:
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = ImmediateMesh.new()
	var mat: StandardMaterial3D = GasFx.material(color)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = mat
	global_transform = Transform3D.IDENTITY


func _process(delta: float) -> void:
	_age += delta
	if _age >= SECONDS:
		queue_free()
		return
	if _age >= _next:
		_next = _age + REDRAW
		_strike()


func _strike() -> void:
	var line: ImmediateMesh = mesh as ImmediateMesh
	line.clear_surfaces()
	var way: Vector3 = to - from
	if way.length() < 0.3:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var eye: Vector3 = -camera.global_basis.z if camera else Vector3.DOWN
	var across: Vector3 = way.normalized().cross(eye).normalized()
	var count: int = maxi(ceili(way.length() / STEP), 3)
	var thick: float = WIDTH * (1.0 - _age / SECONDS) * (1.0 if shift == 0 else 0.6)
	line.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i: int in count + 1:
		var t: float = float(i) / count
		var loose: float = sin(PI * t) * 0.38
		var spot: Vector3 = from + way * t
		spot += across * FxArt.dice.randf_range(-loose, loose)
		spot += Vector3.UP * FxArt.dice.randf_range(-loose, loose)
		var side: Vector3 = across * thick * (0.3 + sin(PI * t))
		line.surface_add_vertex(spot - side)
		line.surface_add_vertex(spot + side)
	line.surface_end()
