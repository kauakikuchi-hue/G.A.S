class_name LampStrip
extends MeshInstance3D
## Régua de cinco luzes: as acesas dizem o quanto está feito. A próxima pisca enquanto alguém
## trabalha, e as cinco ficam firmes no fim. É uma peça só, desenhada no shader.

const COUNT: int = 5
const SHADER: Shader = preload("res://levels/bunker/work/lamp_strip.gdshader")
## Altura e fundo da régua, em metros.
const TALL: float = 0.13
const DEEP: float = 0.04

static var _paint: ShaderMaterial


static func make(wide: float, color: Color = GasFx.TECH) -> LampStrip:
	var strip: LampStrip = LampStrip.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(wide, TALL, DEEP)
	strip.mesh = box
	if _paint == null:
		_paint = ShaderMaterial.new()
		_paint.shader = SHADER
	strip.material_override = _paint
	strip.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	strip.set_instance_shader_parameter(&"color", color)
	strip.show_part(0.0)
	return strip


## Quantas ficam acesas nesta parte do trabalho.
static func lit(part: float) -> int:
	return clampi(floori(part * COUNT + 0.001), 0, COUNT)


func show_part(part: float, busy: bool = false) -> void:
	show_count(lit(part), busy)


## Acende as primeiras `count`; com `busy`, a seguinte pisca.
func show_count(count: int, busy: bool = false) -> void:
	set_instance_shader_parameter(&"lit", float(count))
	set_instance_shader_parameter(&"busy", float(busy and count < COUNT))
