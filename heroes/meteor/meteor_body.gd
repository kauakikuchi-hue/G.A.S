class_name MeteorBody
extends Node3D
## O corpo do Meteoro com o que a chegada pede: a cena dele em órbita, pálpebras e o fogo da queda.

const MODEL: PackedScene = preload("res://heroes/models/meteoro.glb")
const SKIN: Shader = preload("res://heroes/meteor/meteor_skin.gdshader")
const PLASMA: Shader = preload("res://heroes/meteor/plasma.gdshader")
## Meio do corpo, na escala do modelo.
const WAIST: float = 0.45
## A linha dos cílios, em relação ao modelo em repouso.
const LASH: Vector3 = Vector3(0.0152, 0.7355, 0.0472)
const LASH_SIZE: Vector3 = Vector3(0.0135, 0.0017, 0.002)
## A estrela do peito, também em repouso.
const STAR: Vector3 = Vector3(0.0, 0.61, 0.13)

## Já caindo: fica no mergulho, com o ar batendo nele.
var falling: bool = false
var skeleton: Skeleton3D

var _player: AnimationPlayer
var _skin: ShaderMaterial = ShaderMaterial.new()
var _fire: ShaderMaterial = ShaderMaterial.new()
var _sheath: MeshInstance3D = MeshInstance3D.new()
var _lashes: Array[MeshInstance3D] = []
var _time: float = 0.0


func _ready() -> void:
	var model: Node3D = MODEL.instantiate()
	model.position.y = -WAIST
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	# Quem conta os quadros é a cena.
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_skin.shader = SKIN
	_skin.set_shader_parameter("eye", LASH)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var source: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D
		_skin.set_shader_parameter("skin", source.albedo_texture)
		mesh.material_override = _skin
	_add_lashes()
	_add_sheath()
	open_eyes(0.0)
	act(&"orbit", 0.0)


## De 0 (fechados) a 1; `glow` acima de 1 é o clarão.
func open_eyes(amount: float, glow: float = 0.6) -> void:
	_skin.set_shader_parameter("open", amount)
	_skin.set_shader_parameter("glow", glow)
	for lash: MeshInstance3D in _lashes:
		lash.visible = amount < 0.5


## Quanto o corpo queima, de 0 a 1.
func burn(amount: float) -> void:
	_skin.set_shader_parameter("heat", amount)
	_sheath.visible = amount > 0.01
	_sheath.scale = Vector3(1.0, lerpf(0.4, 1.0, amount), 1.0)
	_fire.set_shader_parameter("power", amount)


func eyes() -> Vector3:
	return _carried("Head", Vector3(0.0, LASH.y, LASH.z))


func star() -> Vector3:
	return _carried("Spine02", STAR)


## Mostra o quadro `frame` do movimento.
func act(clip: StringName, frame: float) -> void:
	_player.play(clip)
	_player.seek(frame / 60.0, true)
	# A pálpebra é pintada no rosto, então precisa saber para onde a cabeça foi.
	var head: int = skeleton.find_bone("Head")
	var back: Transform3D = skeleton.get_bone_global_pose(head).affine_inverse()
	_skin.set_shader_parameter("face", Projection(skeleton.get_bone_global_rest(head) * back))


func step(delta: float) -> void:
	_time += delta
	_fire.set_shader_parameter("time", _time)
	if falling:
		act(&"dive", fmod(_time, _player.get_animation(&"dive").length) * 60.0)


## Onde está agora um ponto do corpo que anda junto com o osso `bone`.
func _carried(bone: String, spot: Vector3) -> Vector3:
	var index: int = skeleton.find_bone(bone)
	var local: Vector3 = skeleton.get_bone_global_rest(index).affine_inverse() * spot
	return skeleton.global_transform * skeleton.get_bone_global_pose(index) * local


func _add_lashes() -> void:
	var head: int = skeleton.find_bone("Head")
	var rest: Transform3D = skeleton.get_bone_global_rest(head).affine_inverse()
	var socket: BoneAttachment3D = BoneAttachment3D.new()
	skeleton.add_child(socket)
	socket.bone_name = "Head"
	var dark: StandardMaterial3D = StandardMaterial3D.new()
	dark.albedo_color = Color(0.11, 0.05, 0.06)
	var shape: CapsuleMesh = CapsuleMesh.new()
	shape.radius = LASH_SIZE.y * 0.5
	shape.height = LASH_SIZE.x
	shape.material = dark
	for side: float in [-1.0, 1.0]:
		var lash: MeshInstance3D = MeshInstance3D.new()
		lash.mesh = shape
		var turn: Basis = Basis(Vector3.BACK, PI * 0.5 + 0.12 * side)
		lash.transform = rest * Transform3D(turn, LASH * Vector3(side, 1.0, 1.0))
		socket.add_child(lash)
		_lashes.append(lash)


## Capa de fogo: ponta arredondada na cabeça e cauda longa depois dos pés.
func _add_sheath() -> void:
	_fire.shader = PLASMA
	_fire.set_shader_parameter("smoke", FxNoise.cloud())
	_sheath.mesh = teardrop(0.34, 2.6)
	_sheath.material_override = _fire
	_sheath.position.y = 0.62
	_sheath.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_sheath)
	burn(0.0)


## Gota de fogo com a ponta em cima (UV.y = 0) e a cauda para baixo. `taper` 1 fecha a cauda.
static func teardrop(radius: float, length: float, taper: float = 0.55) -> ArrayMesh:
	const RINGS: int = 28
	const SIDES: int = 32
	var maker: SurfaceTool = SurfaceTool.new()
	maker.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring: int in RINGS + 1:
		# Mais anéis na ponta, que é redonda.
		var t: float = pow(float(ring) / RINGS, 1.9)
		var nose: float = sqrt(1.0 - pow(1.0 - minf(t * 7.0, 1.0), 2.0))
		var wide: float = radius * nose * (1.0 - taper * pow(t, 2.0 - taper))
		for side: int in SIDES + 1:
			var angle: float = TAU * side / SIDES
			var out: Vector3 = Vector3(cos(angle), 0.0, sin(angle))
			maker.set_normal((out + Vector3.UP * maxf(0.8 - t * 5.0, 0.0)).normalized())
			maker.set_uv(Vector2(float(side) / SIDES, t))
			maker.add_vertex(out * wide + Vector3.DOWN * length * t)
	for ring: int in RINGS:
		for side: int in SIDES:
			var a: int = ring * (SIDES + 1) + side
			var b: int = a + SIDES + 1
			for index: int in [a, a + 1, b, a + 1, b + 1, b]:
				maker.add_index(index)
	return maker.commit()
