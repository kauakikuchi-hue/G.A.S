class_name HeroFx
extends RefCounted
## As peças soltas dos efeitos dos heróis: poeira do pouso, raio do velocista e barbatana.

const JAGS: int = 6


## Nuvens baixas que abrem em roda.
static func dust(parent: Node, at: Vector3, size: float, puffs: int = 7) -> void:
	for i: int in puffs:
		var way: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / puffs + FxArt.dice.randf())
		var puff: MeshInstance3D = FxArt.card(FxArt.PUFF, Color(0.42, 0.4, 0.44))
		parent.add_child(puff)
		puff.global_position = at + way * 0.4 * size + Vector3.UP * 0.25
		puff.scale = Vector3.ONE * 0.5 * size
		var spread: Tween = puff.create_tween().set_parallel().set_ease(Tween.EASE_OUT)
		spread.set_trans(Tween.TRANS_CUBIC)
		var end: Vector3 = at + way * (1.3 + 0.5 * FxArt.dice.randf()) * size + Vector3.UP * 0.45
		spread.tween_property(puff, "global_position", end, 0.6)
		spread.tween_property(puff, "scale", Vector3.ONE * 1.25 * size, 0.6)
		spread.tween_method(func(cut: float) -> void: FxArt.erode(puff, cut), 0.1, 1.0, 0.6)
		spread.chain().tween_callback(puff.queue_free)


## Raio quebrado de um ponto ao outro, em três fios que tremem e somem.
static func lightning(parent: Node, from: Vector3, to: Vector3, colors: Array[Color]) -> void:
	for i: int in colors.size():
		var arc: SpeedArc = SpeedArc.new()
		arc.color = colors[i]
		arc.from = from
		arc.to = to
		arc.shift = i
		parent.add_child(arc)


## A barbatana: curva para trás, grossa no meio e fina na borda.
static func fin(color: Color) -> MeshInstance3D:
	var front: PackedVector2Array = [
		Vector2(-0.52, -0.2),
		Vector2(-0.34, 0.14),
		Vector2(-0.08, 0.46),
		Vector2(0.24, 0.7),
		Vector2(0.4, 0.72),
		Vector2(0.3, 0.5),
		Vector2(0.26, 0.24),
		Vector2(0.42, -0.2)
	]
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle: Vector2 = Vector2(0.0, 0.1)
	for i: int in front.size():
		var a: Vector2 = front[i]
		var b: Vector2 = front[(i + 1) % front.size()]
		for side: float in [-1.0, 1.0]:
			var rim: PackedVector2Array = PackedVector2Array([a, b])
			if side > 0.0:
				rim.reverse()
			tool.add_vertex(Vector3(0.09 * side, middle.y, middle.x))
			for point: Vector2 in rim:
				tool.add_vertex(Vector3(0.0, point.y, point.x))
	tool.generate_normals()
	var skin: StandardMaterial3D = StandardMaterial3D.new()
	skin.albedo_color = color
	skin.roughness = 0.3
	skin.rim_enabled = true
	skin.rim = 0.6
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = tool.commit()
	node.material_override = skin
	return node


## A esteira da barbatana: dois riscos de espuma que abrem para trás.
static func wake(parent: Node, at: Vector3, yaw: float) -> void:
	for side: float in [-1.0, 1.0]:
		var line: MeshInstance3D = FxArt.stroke(FxArt.STREAK, Color(0.86, 0.95, 1.0))
		parent.add_child(line)
		var turn: Basis = Basis(Vector3.UP, yaw + side * 0.45)
		var back: Vector3 = turn * Vector3.BACK
		if not FxArt.stretch(
			line, at + Vector3.UP * 0.06, at + back * 1.3 + Vector3.UP * 0.06, 0.2
		):
			line.queue_free()
			continue
		var gone: Tween = line.create_tween().set_parallel()
		gone.tween_property(line, "global_position", line.global_position + back * 0.7, 0.6)
		gone.tween_method(func(cut: float) -> void: FxArt.erode(line, cut), 0.0, 1.0, 0.6)
		gone.chain().tween_callback(line.queue_free)
