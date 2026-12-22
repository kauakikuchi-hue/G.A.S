class_name GroundWarning
extends MeshInstance3D
## Círculo de perigo no chão. O tamanho é exatamente o da área que vai dar dano.

const SHADER: Shader = preload("res://systems/combat/ground_warning.gdshader")
const HEIGHT: float = 0.03

var _mat: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = SHADER
	material_override = _mat


func show_at(center: Vector3, radius: float) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * radius * 2.0
	mesh = plane
	global_position = Vector3(center.x, HEIGHT, center.z)
	set_progress(0.0)
	visible = true


## 0 = acabou de avisar; 1 = o golpe cai agora.
func set_progress(value: float) -> void:
	_mat.set_shader_parameter("progress", clampf(value, 0.0, 1.0))
