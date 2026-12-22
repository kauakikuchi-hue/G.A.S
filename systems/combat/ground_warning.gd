class_name GroundWarning
extends MeshInstance3D
## Área de perigo no chão, círculo ou faixa. O tamanho é exatamente o que vai dar dano.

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
	_show(center, Vector2.ONE * radius * 2.0, 0.0, false)


## Mira que segue um alvo; atualizar com `follow`.
func show_target(center: Vector3, radius: float) -> void:
	show_at(center, radius)
	_mat.set_shader_parameter("target", true)


func follow(center: Vector3) -> void:
	global_position = Vector3(center.x, HEIGHT, center.z)


## Faixa que sai de `origin` na direção `dir`.
func show_lane(origin: Vector3, dir: Vector3, length: float, width: float) -> void:
	_show(origin + dir * length * 0.5, Vector2(width, length), atan2(-dir.x, -dir.z), true)


## 0 = acabou de avisar; 1 = o golpe cai agora.
func set_progress(value: float) -> void:
	_mat.set_shader_parameter("progress", clampf(value, 0.0, 1.0))


func _show(center: Vector3, area: Vector2, yaw: float, lane: bool) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = area
	mesh = plane
	global_position = Vector3(center.x, HEIGHT, center.z)
	global_rotation = Vector3(0.0, yaw, 0.0)
	_mat.set_shader_parameter("size", area)
	_mat.set_shader_parameter("lane", lane)
	_mat.set_shader_parameter("target", false)
	set_progress(0.0)
	visible = true
