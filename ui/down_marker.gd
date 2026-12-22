class_name DownMarker
extends Label3D
## Segundos que restam para levantar quem caiu, e a barra azul do levantar.

const TECH: Color = Color(0.55, 0.85, 1.0)

var clock: DownClock

var _bar: MeshInstance3D = MeshInstance3D.new()
var _mat: ShaderMaterial = ShaderMaterial.new()


func _ready() -> void:
	billboard = BaseMaterial3D.BILLBOARD_ENABLED
	no_depth_test = true
	font_size = 72
	outline_size = 18
	pixel_size = 0.008
	position.y = 2.5
	modulate = TECH
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.3, 0.2)
	_bar.mesh = quad
	_bar.position.y = -1.45
	_mat.shader = HealthBar.SHADER
	_mat.render_priority = 2
	_mat.set_shader_parameter("color", TECH)
	_mat.set_shader_parameter("trail", 0.0)
	_bar.material_override = _mat
	add_child(_bar)


func _process(_delta: float) -> void:
	visible = clock.down
	if not visible:
		return
	text = str(ceili(float(clock.left) / Engine.physics_ticks_per_second))
	_bar.visible = clock.progress() > 0.0
	_mat.set_shader_parameter("health", clock.progress())
