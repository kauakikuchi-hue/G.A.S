class_name FallMarker
extends Node3D
## Em volta de um mutante caído: anel vermelho que esvazia e os segundos até levantar.
## Fica amarelo, com a tecla do golpe, só no que será finalizado agora.

const SHADER: Shader = preload("res://ui/fall_ring.gdshader")
const WAIT: Color = Color(1.0, 0.2, 0.12, 1.0)
const READY: Color = HitSpark.COLOR_PLAYER
## Quanto o anel passa do corpo.
const MARGIN: float = 0.55
const TEXT_HEIGHT: float = 1.15

var enemy: EnemyCube

var _mat: ShaderMaterial = ShaderMaterial.new()
var _ring: MeshInstance3D = MeshInstance3D.new()
var _text: Label3D = Label3D.new()


func setup(new_enemy: EnemyCube) -> FallMarker:
	enemy = new_enemy
	name = "FallMarker"
	return self


func _ready() -> void:
	var plane: PlaneMesh = PlaneMesh.new()
	plane.size = Vector2.ONE * 2.0
	_mat.shader = SHADER
	_ring.mesh = plane
	_ring.material_override = _mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.position.y = 0.05
	add_child(_ring)
	_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_text.no_depth_test = true
	_text.font_size = 64
	_text.outline_size = 18
	_text.pixel_size = 0.008
	_text.position.y = TEXT_HEIGHT
	add_child(_text)
	visible = false


func is_ready_look() -> bool:
	return visible and _text.modulate == READY


func text() -> String:
	return _text.text


func _process(_delta: float) -> void:
	visible = enemy.life.is_fallen() and not enemy.fall.held
	if not visible:
		return
	var ready_now: bool = enemy.fall.is_wanted()
	var tint: Color = READY if ready_now else WAIT
	var size: float = maxf(enemy.stats.body_size.x, enemy.stats.body_size.z) * 0.5 + MARGIN
	_ring.scale = Vector3(size, 1.0, size)
	_mat.set_shader_parameter("color", tint)
	_mat.set_shader_parameter("left", enemy.fall.progress())
	_text.modulate = tint
	if ready_now:
		_text.text = KeyBinds.short(&"attack")
	else:
		_text.text = str(ceili(float(enemy.fall.left) / Engine.physics_ticks_per_second))
