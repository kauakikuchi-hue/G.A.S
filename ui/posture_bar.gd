class_name PostureBar
extends MeshInstance3D
## Barra branca acima do mini-chefe: cheia, ele cai de joelhos.

const SIZE: Vector2 = Vector2(2.6, 0.12)

var posture: Posture

var _mat: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = SIZE
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = ReloadBar.SHADER
	_mat.render_priority = 2
	_mat.set_shader_parameter("color", Color.WHITE)
	_mat.set_shader_parameter("trail", 0.0)
	material_override = _mat


func _physics_process(_delta: float) -> void:
	visible = posture.ratio() > 0.0
	_mat.set_shader_parameter("health", posture.ratio())
