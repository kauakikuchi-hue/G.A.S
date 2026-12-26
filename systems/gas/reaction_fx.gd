class_name ReactionFx
extends RefCounted
## As peças de que são feitos os sinais das reações: fumaça, raio quebrado, corda, corte e vulto.
## Tudo em roxo de gás, menos a cura, que é azul gelo.

const SMOKE: Color = Color(0.5, 0.16, 0.78)
const PALE: Color = Color(0.8, 0.52, 1.0)
const HOT: Color = Color(0.74, 0.24, 1.0)
const ZAP_BENDS: int = 5
## Quanto o risco vem para perto da câmera: na tela é o mesmo lugar, mas o corpo grande de um
## mutante não o engole.
const LIFT: float = 1.6


## O mesmo ponto da tela, na frente dos corpos.
static func toward_camera(parent: Node, at: Vector3, lift: float = LIFT) -> Vector3:
	var camera: Camera3D = parent.get_viewport().get_camera_3d()
	return at + camera.global_basis.z * lift if camera else at


## Bolas de fumaça para todos os lados.
static func smoke(
	parent: Node, at: Vector3, count: int, speed: float, size: float, seconds: float = 0.6
) -> void:
	var turn: float = FxArt.dice.randf() * TAU
	for i: int in count:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, turn + i * TAU / count)
		var pace: float = speed * FxArt.dice.randf_range(0.7, 1.1)
		var tone: Color = SMOKE if i % 3 else HOT
		var wide: Vector3 = Vector3.ONE * size * FxArt.dice.randf_range(0.7, 1.15)
		var rise: Vector3 = Vector3.UP * FxArt.dice.randf_range(0.3, 1.1)
		FxDrift.throw(parent, FxArt.PUFF, tone, at, out * pace + rise, wide, seconds)


## Sopro de um ponto ao outro: a fumaça chega junto com o fim da vida dela.
static func breath(
	parent: Node, from: Vector3, to: Vector3, count: int, color: Color = SMOKE, size: float = 0.6
) -> void:
	var seconds: float = 0.5
	for i: int in count:
		var part: float = float(i) / count
		var spot: Vector3 = from.lerp(to, part * 0.5)
		var side: Vector3 = Vector3(0.0, sin(i * 2.4), cos(i * 2.4)) * 0.4
		var pace: Vector3 = (to - spot) / seconds + side
		var wide: Vector3 = Vector3.ONE * size * (0.6 + 0.6 * part)
		FxDrift.throw(parent, FxArt.PUFF, color, spot, pace, wide, seconds + 0.1 * part, 0.0)


## Brilhos que sobem de um corpo.
static func rise(parent: Node, at: Vector3, color: Color, count: int) -> void:
	for i: int in count:
		var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * 0.45
		var from: Vector3 = at + side + Vector3.UP * 0.15 * i
		var size: Vector3 = Vector3.ONE * FxArt.dice.randf_range(0.35, 0.6)
		FxDrift.throw(parent, FxArt.GLINT, color, from, Vector3.UP * 2.2, size, 0.7, 1.0)


## Raio quebrado entre dois corpos, com um estalo em cada canto.
static func zap(
	parent: Node, from: Vector3, to: Vector3, color: Color = PALE, width: float = 0.5
) -> void:
	var way: Vector3 = to - from
	if way.length() < 0.2:
		return
	var side: Vector3 = way.normalized().cross(Vector3.UP).normalized()
	var last: Vector3 = from
	for i: int in range(1, ZAP_BENDS + 1):
		var next: Vector3 = from + way * i / ZAP_BENDS
		if i < ZAP_BENDS:
			var off: float = (0.34 if i % 2 else -0.34) * FxArt.dice.randf_range(0.5, 1.2)
			next += side * off + Vector3.UP * off * 0.5
		stroke(parent, last, next, color, width, 0.3)
		last = next
	burst(parent, to, color, 1.1)
	var tip: Vector3 = toward_camera(parent, to)
	FxDrift.throw(parent, FxArt.GLINT, color, tip, Vector3.ZERO, Vector3.ONE * 1.5, 0.35)


static func burst(parent: Node, at: Vector3, color: Color, size: float) -> void:
	FxSprite.pop(parent, FxArt.BURST, toward_camera(parent, at), color, size, 0.28)


## Raio que cai do alto em cima deste ponto.
static func sky(parent: Node, at: Vector3, color: Color = PALE) -> void:
	for wide: float in [2.6, 1.7]:
		var size: Vector3 = Vector3(wide, 4.6, 1.0)
		var from: Vector3 = at + Vector3.UP * 2.0
		FxDrift.throw(parent, FxArt.BOLT, color, from, Vector3.ZERO, size, 0.4)
	FxDrift.throw(parent, FxArt.FLARE, Color(HOT, 0.8), at, Vector3.ZERO, Vector3.ONE * 3.0, 0.3)


## Fio de tinta de um ponto ao outro, que seca.
static func stroke(
	parent: Node,
	from: Vector3,
	to: Vector3,
	color: Color,
	width: float,
	seconds: float,
	lift: float = LIFT
) -> void:
	var node: MeshInstance3D = FxArt.stroke(FxArt.STREAK, color)
	parent.add_child(node)
	var start: Vector3 = toward_camera(parent, from, lift)
	if not FxArt.stretch(node, start, toward_camera(parent, to, lift), width):
		node.queue_free()
		return
	var tween: Tween = node.create_tween()
	tween.tween_interval(seconds * 0.35)
	tween.tween_method(func(t: float) -> void: FxArt.erode(node, t), 0.0, 1.0, seconds * 0.65)
	tween.tween_callback(node.queue_free)


## Três voltas de corda que apertam no tronco e somem.
static func rope(body: Node3D, at: Vector3, radius: float) -> void:
	var mat: StandardMaterial3D = GasFx.material(PALE)
	for i: int in 3:
		var loop: TorusMesh = TorusMesh.new()
		loop.outer_radius = radius
		loop.inner_radius = radius - 0.12
		loop.rings = 20
		loop.ring_segments = 6
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = loop
		node.material_override = mat
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(node)
		node.global_position = at + Vector3.UP * (i - 1) * 0.24
		node.rotation = Vector3(0.22 - 0.2 * i, 0.0, 0.18 * (i - 1))
		var tween: Tween = node.create_tween()
		tween.tween_property(node, "scale", Vector3.ONE, 0.14).from(Vector3.ONE * 1.9)
		tween.tween_interval(0.7)
		tween.tween_property(node, "scale", Vector3(1.25, 0.1, 1.25), 0.16)
		tween.tween_callback(node.queue_free)


## Corte atravessado no corpo, de cima para baixo na tela.
static func slash(parent: Node, at: Vector3, color: Color, size: float) -> void:
	var camera: Camera3D = parent.get_viewport().get_camera_3d()
	var right: Vector3 = camera.global_basis.x if camera else Vector3.RIGHT
	var half: Vector3 = (right + Vector3.UP * 0.8).normalized() * size * 0.5
	stroke(parent, at + half, at - half, color, 0.8, 0.5)


## Cópia parada do corpo do agente com este material. Quem pede é quem a apaga.
static func shape(agent: AgentCube, mat: StandardMaterial3D) -> Node3D:
	var look: AgentLook = agent.get_node("Model") as AgentLook
	if look.is_shown():
		return look.leave_ghost(mat)
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = (agent.get_node("Body/Mesh") as MeshInstance3D).mesh
	box.material_override = mat
	agent.get_parent().add_child(box)
	box.global_transform = (agent.get_node("Body/Mesh") as Node3D).global_transform
	return box


## O vulto do agente parado onde ele estava.
static func ghost(agent: AgentCube, color: Color, seconds: float) -> void:
	var mat: StandardMaterial3D = GasFx.material(color)
	var body: Node3D = shape(agent, mat)
	mat.albedo_color.a = color.a
	var tween: Tween = body.create_tween()
	tween.tween_interval(seconds * 0.4)
	tween.tween_property(mat, "albedo_color:a", 0.0, seconds * 0.6)
	tween.tween_callback(body.queue_free)
