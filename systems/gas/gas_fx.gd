class_name GasFx
extends RefCounted
## Efeitos do gás, sempre em roxo saturado (código de cores).

const COLOR: Color = Color(0.66, 0.18, 1.0, 0.8)
## As outras duas tintas do jogo: cura e tecnologia, e o branco do que é neutro.
const TECH: Color = Color(0.66, 0.84, 1.0)
const NEUTRAL: Color = Color(0.9, 0.885, 0.92)


static func material(color: Color = COLOR) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	return mat


## Onda no chão que abre até o raio real do efeito.
static func ring(parent: Node, center: Vector3, radius: float, color: Color = COLOR) -> void:
	_wave(parent, center, color, 0.3, radius * 2.0, 0.16)


## Onda que fecha até o centro: puxão.
static func implosion(parent: Node, center: Vector3, radius: float) -> void:
	_wave(parent, center, COLOR, radius * 2.0, 0.5, 0.25)


static func bolt(parent: Node, from: Vector3, to: Vector3, color: Color = COLOR) -> void:
	var node: MeshInstance3D = FxArt.stroke(FxArt.STREAK, color)
	parent.add_child(node)
	if not FxArt.stretch(node, from, to, 0.34):
		node.queue_free()
		return
	_dry(node.create_tween(), node, 0.18)


static func _wave(
	parent: Node, center: Vector3, color: Color, from: float, to: float, seconds: float
) -> void:
	WaterRipples.splash(center, minf(maxf(from, to) * 0.22, 0.9), 1.1)
	var node: MeshInstance3D = FxArt.stroke(FxArt.WAVE, color)
	parent.add_child(node)
	node.global_position = center + Vector3.UP * 0.08
	var turn: Basis = Basis(Vector3.UP, FxArt.dice.randf() * TAU)
	node.basis = turn * Basis.from_scale(Vector3(from, 1.0, from))
	var grow: Callable = func(size: float) -> void:
		node.basis = turn * Basis.from_scale(Vector3(size, 1.0, size))
	var tween: Tween = node.create_tween()
	tween.tween_method(grow, from, to, seconds).set_ease(Tween.EASE_OUT)
	_dry(tween, node, 0.2)


static func _dry(tween: Tween, node: MeshInstance3D, seconds: float) -> void:
	var fade: Callable = func(t: float) -> void: FxArt.erode(node, t)
	tween.tween_method(fade, 0.0, 1.0, seconds)
	tween.tween_callback(node.queue_free)
