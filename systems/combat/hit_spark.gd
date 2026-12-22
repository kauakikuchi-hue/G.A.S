class_name HitSpark
extends Node3D
## Clarão e estilhaços no ponto de contato, voando na direção do golpe.
## Amarelo = dano do jogador; vermelho = dano inimigo (código de cores).

const COLOR_PLAYER: Color = Color(1.0, 0.86, 0.2, 1.0)
const LIFE: float = 0.35


static func spawn(
	parent: Node,
	point: Vector3,
	color: Color = COLOR_PLAYER,
	power: float = 1.0,
	direction: Vector3 = Vector3.UP
) -> HitSpark:
	var spark: HitSpark = HitSpark.new()
	parent.add_child(spark)
	spark.global_position = point
	spark._make_flash(color, power)
	spark._make_shards(color, power, direction)
	spark.create_tween().tween_callback(spark.queue_free).set_delay(LIFE + 0.1)
	return spark


func _material(color: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	return mat


func _make_flash(color: Color, power: float) -> void:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 6
	var mat: StandardMaterial3D = _material(color)
	mat.no_depth_test = true
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.scale = Vector3.ONE * 0.3 * power
	add_child(node)
	var tween: Tween = node.create_tween().set_parallel(true)
	tween.tween_property(node, "scale", Vector3.ONE * 0.9 * power, 0.12)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.12)


func _make_shards(color: Color, power: float, direction: Vector3) -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE * 0.13 * power
	box.material = _material(color)
	var shards: CPUParticles3D = CPUParticles3D.new()
	shards.mesh = box
	shards.one_shot = true
	shards.explosiveness = 1.0
	shards.amount = int(8.0 * power)
	shards.lifetime = LIFE
	shards.direction = direction + Vector3.UP * 0.5
	shards.spread = 40.0
	shards.initial_velocity_min = 4.0 * power
	shards.initial_velocity_max = 9.0 * power
	shards.gravity = Vector3.DOWN * 18.0
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	shards.scale_amount_curve = curve
	add_child(shards)
	shards.emitting = true
