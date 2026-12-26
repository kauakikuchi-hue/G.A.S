class_name WaterBurst
extends Node3D
## Um corpo atravessando a água, em camadas: a parede que abre, a coluna que ele puxa junto e fica
## no ar, as gotas que caem e a espuma que se espalha. Ao entrar de cabeça, o maior espirro vem um
## instante depois do corpo, como no vídeo "Salto-Delfin 1" (Wikimedia Commons).

const CROWN: Shader = preload("res://heroes/fx/crown.gdshader")
const FOAM: Shader = preload("res://heroes/fx/foam.gdshader")
const FOAM_SECONDS: float = 1.7
const CROWN_SECONDS: float = 0.75

static var _inks: Dictionary[Shader, ShaderMaterial] = {}

var _size: float = 1.0
## Para onde a água é jogada, além de para cima.
var _way: Vector3 = Vector3.ZERO
var _late: float = 0.0
var _age: float = 0.0
var _crowns: Array[MeshInstance3D] = []
var _foam: MeshInstance3D
var _drops: GPUParticles3D


## Saindo da água: estreito e alto, puxado pelo corpo.
static func rise(parent: Node, at: Vector3, way: Vector3, size: float) -> WaterBurst:
	return _make(parent, at, way * 0.5, size, 0.0)


## Entrando: baixo no toque e grande logo depois.
static func plunge(parent: Node, at: Vector3, way: Vector3, size: float) -> WaterBurst:
	return _make(parent, at, way * 0.25, size * 1.35, 0.09)


static func _make(parent: Node, at: Vector3, way: Vector3, size: float, late: float) -> WaterBurst:
	var burst: WaterBurst = WaterBurst.new()
	burst._size = size
	burst._way = way
	burst._late = late
	parent.add_child(burst)
	burst.global_position = Vector3(at.x, 0.03, at.z)
	WaterRipples.splash(at, minf(1.1 * size, 2.0), 1.6)
	return burst


func _ready() -> void:
	for i: int in 2:
		var crown: MeshInstance3D = _piece(_wall(), CROWN)
		crown.scale = Vector3(0.8 - 0.35 * i, 1.0 + 1.1 * i, 0.8 - 0.35 * i) * _size
		crown.visible = false
		_crowns.append(crown)
	_foam = _piece(FxArt.plane(), FOAM)
	_foam.scale = Vector3.ONE * 3.6 * _size
	_foam.position.y = 0.01
	_drops = _spray()
	add_child(_drops)
	if _late <= 0.0:
		_drops.emitting = true


func _process(delta: float) -> void:
	var before: float = _age
	_age += delta
	if before < _late and _age >= _late:
		_drops.emitting = true
	var part: float = (_age - _late) / CROWN_SECONDS
	for crown: MeshInstance3D in _crowns:
		crown.visible = part >= 0.0 and part < 1.0
		crown.set_instance_shader_parameter(&"age", clampf(part, 0.0, 1.0))
	_foam.set_instance_shader_parameter(&"age", clampf(_age / FOAM_SECONDS, 0.0, 1.0))
	if _age > FOAM_SECONDS:
		queue_free()


func _piece(mesh: Mesh, look: Shader) -> MeshInstance3D:
	if not _inks.has(look):
		var ink: ShaderMaterial = ShaderMaterial.new()
		ink.shader = look
		ink.set_shader_parameter("noise", FxNoise.swell())
		_inks[look] = ink
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _inks[look]
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# A parede cresce no shader: sem folga, ela some na beirada da tela.
	node.extra_cull_margin = 4.0
	node.set_instance_shader_parameter(&"seed", FxArt.dice.randf())
	add_child(node)
	return node


static func _wall() -> CylinderMesh:
	var wall: CylinderMesh = CylinderMesh.new()
	wall.top_radius = 1.0
	wall.bottom_radius = 1.0
	wall.height = 1.0
	wall.radial_segments = 36
	wall.rings = 6
	wall.cap_top = false
	wall.cap_bottom = false
	return wall


func _spray() -> GPUParticles3D:
	var move: ParticleProcessMaterial = ParticleProcessMaterial.new()
	move.direction = (Vector3.UP * 1.6 + _way).normalized()
	move.spread = 34.0
	move.initial_velocity_min = 3.0 * _size
	move.initial_velocity_max = 7.0 * _size
	move.gravity = Vector3.DOWN * 15.0
	move.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	move.emission_sphere_radius = 0.45 * _size
	move.scale_min = 0.35
	move.scale_max = 1.3
	move.particle_flag_align_y = true
	var shrink: Curve = Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(0.7, 0.8))
	shrink.add_point(Vector2(1.0, 0.0))
	var fade: CurveTexture = CurveTexture.new()
	fade.curve = shrink
	move.scale_curve = fade
	var drop: SphereMesh = SphereMesh.new()
	drop.radius = 0.045
	drop.height = 0.16
	drop.radial_segments = 8
	drop.rings = 4
	drop.material = GasFx.material(Color(0.7, 0.8, 0.86, 1.0))
	var spray: GPUParticles3D = GPUParticles3D.new()
	spray.amount = 46
	spray.lifetime = 0.95
	spray.one_shot = true
	spray.explosiveness = 0.88
	spray.emitting = false
	spray.process_material = move
	spray.draw_pass_1 = drop
	spray.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(12, 9, 12))
	return spray
