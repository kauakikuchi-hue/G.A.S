class_name ReloadBar
extends MeshInstance3D
## Barra fina sob a de vida, que enche durante a recarga.

const SHADER: Shader = preload("res://ui/health_bar.gdshader")

var _mat: ShaderMaterial = ShaderMaterial.new()

@onready var _shot: AgentShot = $"../Shot"


func _ready() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.0, 0.1)
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = SHADER
	_mat.render_priority = 2
	_mat.set_shader_parameter("color", Color(0.95, 0.95, 0.92))
	_mat.set_shader_parameter("trail", 0.0)
	material_override = _mat


func _physics_process(_delta: float) -> void:
	visible = _shot.magazine.is_reloading()
	_mat.set_shader_parameter("health", _shot.magazine.progress())
