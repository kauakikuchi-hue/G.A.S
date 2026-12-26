class_name Puddle
extends MeshInstance3D
## O que ficou no chão de quem bebeu demais. Só pintura: não escorrega nem machuca.

const PAINT: Shader = preload("res://levels/base/routine/puddle.gdshader")
const LIFT: float = 0.012

static var _noise: NoiseTexture2D

## Alguém já vem limpar.
var is_claimed: bool = false
## Quadro da rotina em que ela seca sozinha.
var dries_at: int = 0


func setup(wide: float, seed_at: float) -> Puddle:
	var flat: PlaneMesh = PlaneMesh.new()
	flat.size = Vector2.ONE * wide
	mesh = flat
	var paint: ShaderMaterial = ShaderMaterial.new()
	paint.shader = PAINT
	paint.set_shader_parameter(&"noise", grain())
	paint.set_shader_parameter(&"seed", seed_at)
	material_override = paint
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	layers = HomeBase.SCENERY
	return self


## Cresce até `part` do tamanho dela, de 0 a 1.
func spread_to(part: float) -> void:
	_slide(&"spread", part, 0.55).set_ease(Tween.EASE_OUT)


func wipe(seconds: float) -> void:
	_slide(&"gone", 1.0, seconds).finished.connect(queue_free)


func _slide(knob: StringName, to: float, seconds: float) -> Tween:
	var paint: ShaderMaterial = material_override as ShaderMaterial
	var from: float = paint.get_shader_parameter(knob) if paint.get_shader_parameter(knob) else 0.0
	var tween: Tween = create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_method(
		func(t: float) -> void: paint.set_shader_parameter(knob, t), from, to, seconds
	)
	return tween


## O ruído de apoio das máscaras: feito por conta, não é figura.
static func grain() -> NoiseTexture2D:
	if _noise == null:
		var field: FastNoiseLite = FastNoiseLite.new()
		field.seed = 7
		field.frequency = 0.02
		_noise = NoiseTexture2D.new()
		_noise.width = 128
		_noise.height = 128
		_noise.seamless = true
		_noise.noise = field
	return _noise
