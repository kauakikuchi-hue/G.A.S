class_name GasFx
extends RefCounted
## Efeitos do gás, sempre em roxo saturado (código de cores).

const COLOR: Color = Color(0.66, 0.18, 1.0, 0.8)


static func material(color: Color = COLOR) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	return mat


## Anel no chão que abre até o raio real do efeito.
static func ring(parent: Node, center: Vector3, radius: float, color: Color = COLOR) -> void:
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = 0.88
	mesh.outer_radius = 1.0
	mesh.rings = 32
	mesh.ring_segments = 6
	var node: MeshInstance3D = _add(parent, mesh, color)
	node.global_position = center + Vector3.UP * 0.2
	node.scale = Vector3.ONE * 0.3
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * radius, 0.16).set_ease(Tween.EASE_OUT)
	_fade(tween, node)


## Anel que fecha até o centro: puxão.
static func implosion(parent: Node, center: Vector3, radius: float) -> void:
	var mesh: TorusMesh = TorusMesh.new()
	mesh.inner_radius = 0.92
	mesh.outer_radius = 1.0
	mesh.rings = 32
	mesh.ring_segments = 6
	var node: MeshInstance3D = _add(parent, mesh, COLOR)
	node.global_position = center + Vector3.UP * 0.2
	node.scale = Vector3.ONE * radius
	var tween: Tween = node.create_tween()
	tween.tween_property(node, "scale", Vector3.ONE * 0.5, 0.25).set_ease(Tween.EASE_IN)
	_fade(tween, node)


static func bolt(parent: Node, from: Vector3, to: Vector3, color: Color = COLOR) -> void:
	if from.distance_to(to) < 0.05:
		return
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.12, 0.12, from.distance_to(to))
	var node: MeshInstance3D = _add(parent, mesh, color)
	node.look_at_from_position((from + to) * 0.5, to, Vector3.UP)
	_fade(node.create_tween(), node)


static func _add(parent: Node, mesh: Mesh, color: Color) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material(color)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


static func _fade(tween: Tween, node: MeshInstance3D) -> void:
	tween.tween_property(node.material_override, "albedo_color:a", 0.0, 0.15)
	tween.tween_callback(node.queue_free)
