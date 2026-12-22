class_name HealthBar
extends MeshInstance3D
## Barra de vida acima do corpo. O pedaço perdido fica branco um instante e some.

const SHADER: Shader = preload("res://ui/health_bar.gdshader")

@export var color: Color = Color(0.45, 0.85, 0.5, 1.0)
## Só aparece depois do primeiro dano (inimigos), para não encher a tela.
@export var hide_when_full: bool = false
@export var bar_size: Vector2 = Vector2(1.0, 0.15)

var _trail: float = 1.0
var _mat: ShaderMaterial = ShaderMaterial.new()

@onready var _damageable: Damageable = $"../Damageable"


func _ready() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = bar_size
	mesh = quad
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_mat.shader = SHADER
	_mat.render_priority = 2
	_mat.set_shader_parameter("color", color)
	material_override = _mat


## Vida sobre a máxima original; o pedaço que o gás levou fica roxo.
func ratio() -> float:
	return _damageable.health / _damageable.base_max


func _physics_process(_delta: float) -> void:
	var now: float = ratio()
	_trail = maxf(now, move_toward(_trail, now, 0.012))
	visible = now > 0.0 and not (hide_when_full and now >= 1.0)
	_mat.set_shader_parameter("health", now)
	_mat.set_shader_parameter("trail", _trail)
	_mat.set_shader_parameter("cap", _damageable.max_health / _damageable.base_max)
