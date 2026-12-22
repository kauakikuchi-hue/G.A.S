class_name HitSpark
extends MeshInstance3D
## Faísca no ponto de contato. Amarelo = dano do jogador (código de cores).

const COLOR_PLAYER: Color = Color(1.0, 0.86, 0.2, 1.0)


static func spawn(parent: Node, point: Vector3, color: Color = COLOR_PLAYER) -> HitSpark:
	var spark: HitSpark = HitSpark.new()
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = 12
	mesh.rings = 6
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.no_depth_test = true
	mesh.material = mat
	spark.mesh = mesh
	spark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(spark)
	spark.global_position = point
	spark.scale = Vector3.ONE * 0.25
	var tween: Tween = spark.create_tween().set_parallel(true)
	tween.tween_property(spark, "scale", Vector3.ONE * 0.8, 0.12)
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.12)
	tween.chain().tween_callback(spark.queue_free)
	return spark
