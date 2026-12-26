class_name MeteorFire
extends Node3D
## Uma fogueira do estrago: labaredas de tamanhos diferentes que dançam, a luz delas no chão e
## brasas subindo. A forma vem do ruído em movimento, como no RiME; nenhuma chama é desenho pronto.

const FLAME: Shader = preload("res://systems/fx/flame.gdshader")
const SMOKE: Shader = preload("res://systems/fx/puff_particle.gdshader")
const HALO: Shader = preload("res://systems/fx/halo.gdshader")
## Fora do alcance da mancha queimada, que pintaria o fogo de preto.
const LAYER: int = 1 << 5
## Lado e tamanho das labaredas em volta da maior.
const LICKS: Array[Vector2] = [Vector2(0.0, 1.0), Vector2(-0.3, 0.62), Vector2(0.27, 0.5)]
## Largura em relação à altura. Sobra vazio dos lados, para a chama ter onde dançar.
const WIDE: float = 0.95
const GROW: float = 24.0
## Só fogueira alta solta fumaça, e fina: a luta tem de aparecer atrás dela.
const SMOKES_FROM: float = 2.4

static var _quad: QuadMesh
static var _flat: PlaneMesh
static var _flame: ShaderMaterial
static var _halo: ShaderMaterial
static var _soot: ShaderMaterial

var _tongues: Array[MeshInstance3D] = []
var _late: int = 0
var _glow: MeshInstance3D


## `tall` = altura em metros. `late` faz cada fogueira dançar de um jeito. `across` = o lado da
## tela, para as labaredas se espalharem de frente para a câmera.
func setup(tall: float, late: int, across: Vector3 = Shop.SCREEN_RIGHT) -> MeteorFire:
	_prepare()
	_late = late
	for i: int in LICKS.size():
		var size: float = tall * LICKS[i].y
		var tongue: MeshInstance3D = _piece(_quad, _flame)
		tongue.scale = Vector3(size * WIDE, size, 1.0)
		# Uma atrás da outra na tela, para nunca trocarem de ordem.
		tongue.position = across * LICKS[i].x * tall + across.cross(Vector3.UP) * 0.12 * i
		tongue.set_instance_shader_parameter(&"seed", fmod(late * 0.137 + i * 0.31, 1.0))
		_tongues.append(tongue)
	_glow = _piece(_flat, _halo)
	_glow.scale = Vector3.ONE * tall * 2.2
	_glow.position.y = 0.05
	_glow.set_instance_shader_parameter(&"seed", fmod(late * 0.137, 1.0))
	add_child(_embers(tall))
	if tall > SMOKES_FROM:
		var column: CPUParticles3D = _smoke(tall)
		column.position -= across.cross(Vector3.UP) * 0.3
		add_child(column)
	return self


## Um quadro de todas as fogueiras.
static func burn(age: int) -> void:
	_prepare()
	_flame.set_shader_parameter(&"age", age / 60.0)
	_halo.set_shader_parameter(&"age", age / 60.0)


## Pega fogo aos poucos.
func step(age: int) -> void:
	var lit: float = clampf((age - _late % 9) / GROW, 0.0, 1.0)
	if lit == 1.0 and age > GROW + 12.0:
		return
	var power: float = 1.0 - pow(1.0 - lit, 3.0)
	for tongue: MeshInstance3D in _tongues:
		tongue.set_instance_shader_parameter(&"strength", power)
	_glow.set_instance_shader_parameter(&"strength", power * 0.55)


static func _prepare() -> void:
	if _quad:
		return
	_quad = QuadMesh.new()
	_quad.center_offset = Vector3(0.0, 0.5, 0.0)
	_flat = PlaneMesh.new()
	_flat.size = Vector2.ONE
	_flame = ShaderMaterial.new()
	_flame.shader = FLAME
	_flame.set_shader_parameter(&"noise", FxNoise.swell())
	_halo = ShaderMaterial.new()
	_halo.shader = HALO
	_soot = ShaderMaterial.new()
	_soot.shader = SMOKE
	_soot.set_shader_parameter(&"noise", FxNoise.swell())
	_soot.set_shader_parameter(&"below", Color(0.9, 0.16, 0.07, 0.5))


func _piece(mesh: Mesh, look: Material) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.layers = LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _embers(tall: float) -> CPUParticles3D:
	var look: StandardMaterial3D = StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.vertex_color_use_as_albedo = true
	var shape: BoxMesh = BoxMesh.new()
	shape.size = Vector3.ONE * 0.05
	shape.material = look
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1.0, 0.86, 0.5))
	fade.set_color(1, Color(0.5, 0.06, 0.02))
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.0))
	var bits: CPUParticles3D = CPUParticles3D.new()
	bits.mesh = shape
	bits.layers = LAYER
	bits.amount = 7
	bits.lifetime = 1.5
	bits.preprocess = 0.5
	bits.position.y = tall * 0.25
	bits.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	bits.emission_sphere_radius = tall * 0.2
	bits.direction = Vector3.UP
	bits.spread = 25.0
	bits.gravity = Vector3.UP * 0.7
	bits.initial_velocity_min = tall * 0.4
	bits.initial_velocity_max = tall * 0.95
	bits.scale_amount_min = 0.5
	bits.scale_amount_max = 1.2
	bits.scale_amount_curve = shrink
	bits.color_ramp = fade
	bits.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return bits


func _smoke(tall: float) -> CPUParticles3D:
	var shape: QuadMesh = QuadMesh.new()
	shape.size = Vector2.ONE * tall * 0.42
	shape.material = _soot
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(0.2, 0.17, 0.18))
	fade.set_color(1, Color(0.38, 0.36, 0.4))
	var grow: Curve = Curve.new()
	grow.add_point(Vector2(0.0, 0.2))
	grow.add_point(Vector2(0.4, 0.8))
	grow.add_point(Vector2(1.0, 1.0))
	var cloud: CPUParticles3D = CPUParticles3D.new()
	cloud.mesh = shape
	cloud.layers = LAYER
	cloud.amount = 5
	cloud.lifetime = 2.2
	cloud.position.y = tall * 0.62
	cloud.direction = Vector3.UP
	cloud.spread = 10.0
	cloud.gravity = Vector3(0.35, 0.2, -0.35)
	cloud.initial_velocity_min = tall * 0.3
	cloud.initial_velocity_max = tall * 0.42
	cloud.scale_amount_min = 0.75
	cloud.scale_amount_max = 1.2
	cloud.scale_amount_curve = grow
	cloud.angle_max = 360.0
	cloud.color_ramp = fade
	cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cloud
