class_name GroundWarning
extends MeshInstance3D
## Área de perigo no chão, círculo ou faixa. A borda clara é exatamente o limite do dano; a folha
## passa um pouco dela só para a sombra que a separa do piso.

const SHADER: Shader = preload("res://systems/combat/ground_warning.gdshader")
const HEIGHT: float = 0.03
## Folga da folha em volta da área, em metros. A mira de alvo único começa aberta: pede mais.
const MARGIN: float = 0.25
const TARGET_MARGIN: float = 1.2

var _mat: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	top_level = true
	visible = false
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = SHADER
	_mat.set_shader_parameter("noise", FxNoise.swell())
	material_override = _mat


func show_at(center: Vector3, radius: float) -> void:
	_show(center, Vector2.ONE * radius * 2.0, 0.0, false)


## Mira que segue um alvo; atualizar com `follow`.
func show_target(center: Vector3, radius: float) -> void:
	_show(center, Vector2.ONE * radius * 2.0, 0.0, false, TARGET_MARGIN)
	_mat.set_shader_parameter("target", true)


func follow(center: Vector3) -> void:
	global_position = Vector3(center.x, HEIGHT, center.z)


## Faixa que sai de `origin` na direção `dir`.
func show_lane(origin: Vector3, dir: Vector3, length: float, width: float) -> void:
	_show(origin + dir * length * 0.5, Vector2(width, length), atan2(-dir.x, -dir.z), true)


## 0 = acabou de avisar; 1 = o golpe cai agora.
func set_progress(value: float) -> void:
	_mat.set_shader_parameter("progress", clampf(value, 0.0, 1.0))


## Largura e comprimento da área de dano, em metros.
func area() -> Vector2:
	return _mat.get_shader_parameter("size")


func _show(
	center: Vector3, covered: Vector2, yaw: float, lane: bool, margin: float = MARGIN
) -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = covered + Vector2.ONE * margin * 2.0
	mesh = plane
	global_position = Vector3(center.x, HEIGHT, center.z)
	global_rotation = Vector3(0.0, yaw, 0.0)
	_mat.set_shader_parameter("size", covered)
	_mat.set_shader_parameter("margin", margin)
	_mat.set_shader_parameter("lane", lane)
	_mat.set_shader_parameter("target", false)
	set_progress(0.0)
	visible = true
