class_name SlowVeil
extends CanvasLayer
## A tela de quem vê o mundo pelo velocista: a cor sai, o centro fica nítido e a borda se parte em
## azul e verde. O efeito entra num instante e sai devagar.

const LOOK: Shader = preload("res://heroes/fx/slow_veil.gdshader")
const FADE: float = 0.35

var _left: float = 1.0
var _age: float = 0.0
var _mat: ShaderMaterial = ShaderMaterial.new()


static func play(from: Node, frames: int) -> void:
	var veil: SlowVeil = SlowVeil.new()
	veil._left = float(frames) / Engine.physics_ticks_per_second
	from.add_child(veil)


func _ready() -> void:
	layer = 0
	_mat.shader = LOOK
	var cover: ColorRect = ColorRect.new()
	cover.material = _mat
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cover)


func _process(delta: float) -> void:
	_age += delta
	_left -= delta
	if _left <= 0.0 or not SlowTime.is_on():
		_left = minf(_left, FADE)
	if _left <= -FADE:
		queue_free()
	_mat.set_shader_parameter("amount", clampf(minf(_age / 0.12, (_left + FADE) / FADE), 0.0, 1.0))
	_mat.set_shader_parameter("age", _age)
