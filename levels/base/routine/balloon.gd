class_name Balloon
extends MeshInstance3D
## Balão com um desenho em cima de alguém. Abre com um pulinho, acompanha a cabeça e fecha.

const PAINT: Shader = preload("res://levels/base/routine/balloon.gdshader")
## Na ordem em que o desenho está em balloon.gdshader.
const ICONS: Array[StringName] = [&"bang", &"angry", &"bolt", &"dizzy", &"sleep", &"note", &"mug"]
const SIZE: float = 0.72
const ABOVE: float = 0.86
const POP: float = 0.16

var _who: Patron
var _left: float = 0.0
var _life: float = 0.0


func setup(who: Patron, icon: StringName, seconds: float) -> Balloon:
	_who = who
	_left = seconds
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2.ONE * SIZE
	mesh = quad
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = PAINT
	paint.render_priority = 2
	paint.set_shader_parameter(&"icon", ICONS.find(icon))
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return self


func is_over(who: Patron) -> bool:
	return who == _who


func _process(delta: float) -> void:
	_life += delta
	_left -= delta
	if _left <= 0.0 or _who.is_away:
		queue_free()
		return
	visible = _who.on_screen
	if not visible:
		return
	var open: float = minf(_life / POP, 1.0)
	var bounce: float = 1.0 + 0.18 * sin(open * PI)
	var size: float = maxf(open * bounce * minf(_left / POP, 1.0), 0.01)
	(material_override as ShaderMaterial).set_shader_parameter(&"life", _life)
	global_transform = Transform3D(
		Basis.from_scale(Vector3.ONE * size), _who.bone_point("Head") + Vector3.UP * ABOVE * size
	)
