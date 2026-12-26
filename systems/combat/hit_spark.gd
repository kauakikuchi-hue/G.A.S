class_name HitSpark
extends Node3D
## Estalo no ponto de contato e fagulhas voando na direção do golpe.
## Amarelo = dano do jogador; vermelho = dano inimigo (código de cores).

const COLOR_PLAYER: Color = Color(1.0, 0.9, 0.52, 1.0)
const DUST: Color = Color(0.56, 0.55, 0.56)
const LIFE: float = 0.35
const BURST_SECONDS: float = 0.2
const CHIP_SIZE: float = 0.42

static var _shrink: Curve


static func spawn(
	parent: Node,
	point: Vector3,
	color: Color = COLOR_PLAYER,
	power: float = 1.0,
	direction: Vector3 = Vector3.UP
) -> HitSpark:
	WaterRipples.splash(point, 0.2, 0.45 * power)
	var spark: HitSpark = HitSpark.new()
	parent.add_child(spark)
	spark.global_position = point
	FxSprite.pop(spark, FxArt.BURST, point, color, 1.05 * power, BURST_SECONDS)
	spark._throw_chips(color, power, direction)
	spark.create_tween().tween_callback(spark.queue_free).set_delay(LIFE + 0.1)
	return spark


## Golpe de aliado: só uma poeira pequena, para o do jogador se destacar.
static func dust(parent: Node, point: Vector3) -> FxSprite:
	return FxSprite.pop(parent, FxArt.DUST, point, DUST, 0.55, 0.3)


func _throw_chips(color: Color, power: float, direction: Vector3) -> void:
	if _shrink == null:
		_shrink = Curve.new()
		_shrink.add_point(Vector2(0.0, 1.0))
		_shrink.add_point(Vector2(1.0, 0.0))
	var chips: CPUParticles3D = CPUParticles3D.new()
	chips.mesh = FxArt.quad()
	chips.material_override = FxArt.ink(FxArt.CHIP)
	FxArt.paint(chips, color)
	chips.scale_amount_min = CHIP_SIZE * power * 0.5
	chips.scale_amount_max = CHIP_SIZE * power
	chips.one_shot = true
	chips.explosiveness = 1.0
	chips.amount = maxi(int(8.0 * power), 3)
	chips.lifetime = LIFE
	chips.direction = direction + Vector3.UP * 0.5
	chips.spread = 38.0
	chips.initial_velocity_min = 4.0 * power
	chips.initial_velocity_max = 9.0 * power
	chips.gravity = Vector3.DOWN * 18.0
	chips.particle_flag_align_y = true
	chips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chips.scale_amount_curve = _shrink
	add_child(chips)
	chips.emitting = true
