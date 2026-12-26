class_name WitnessBody
extends Node3D
## O corpo da testemunha: o civil do projeto vestido de cientista, amarrado ou solto. Só desenho.
## A frente é +Z.

const MODEL: PackedScene = preload("res://third_party/kenney_mini_characters/character-male-a.glb")
const SHADER: Shader = preload("res://levels/bunker/contracts/witness_cloth.gdshader")
const ROPE: Color = Color(0.5, 0.44, 0.36)
const SIZE: float = 1.75
const LOOPS: Array[String] = ["sit", "idle", "walk", "sprint"]
## Braços colados no corpo, por baixo da corda.
const ARMS: Dictionary[String, float] = {"arm-left": -1.25, "arm-right": 1.25}
## Altura, meia largura e meia profundidade de cada volta de corda, no tamanho do modelo.
const TURNS: Array[Vector3] = [
	Vector3(-0.005, 0.2, 0.15), Vector3(0.032, 0.205, 0.155), Vector3(0.068, 0.2, 0.15)
]
const THICK: float = 0.019

static var _cloth: Dictionary[bool, ShaderMaterial] = {}
static var _rope: StandardMaterial3D
static var _dressed: Dictionary[Mesh, ArrayMesh] = {}

var _anim: AnimationPlayer
var _skeleton: Skeleton3D
var _ropes: Node3D
var _tied: bool = false


func _init() -> void:
	var model: Node3D = MODEL.instantiate()
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_skeleton = model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var part: MeshInstance3D = node as MeshInstance3D
		var source: BaseMaterial3D = part.mesh.surface_get_material(0) as BaseMaterial3D
		part.mesh = _with_rest(part.mesh)
		part.material_override = _paint(source.albedo_texture, false)
	for loop: String in LOOPS:
		_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_add_skirt()
	# Depois da animação do quadro, senão ela solta os braços.
	process_priority = 10
	_anim.play("idle")


func _process(_delta: float) -> void:
	if _tied:
		_bind_arms()


func tie() -> void:
	_tied = true
	_ropes = _hold_on("torso")
	for turn: Vector3 in TURNS:
		var ring: TorusMesh = TorusMesh.new()
		ring.inner_radius = 1.0 - THICK / turn.y
		ring.outer_radius = 1.0 + THICK / turn.y
		ring.rings = 20
		ring.ring_segments = 6
		ring.material = _rope_paint()
		var node: MeshInstance3D = MeshInstance3D.new()
		node.mesh = ring
		node.position.y = turn.x
		node.scale = Vector3(turn.y, turn.y, turn.z)
		node.rotation.z = 0.06 if _ropes.get_child_count() % 2 == 0 else -0.05
		_ropes.add_child(node)
	play("sit")


func untie() -> void:
	_tied = false
	if _ropes:
		_ropes.queue_free()
		_ropes = null


func play(action: String, pace: float = 1.0) -> void:
	_anim.speed_scale = pace
	if _anim.current_animation != action:
		_anim.play(action, 0.12)


func _bind_arms() -> void:
	for bone: String in ARMS:
		var index: int = _skeleton.find_bone(bone)
		_skeleton.set_bone_pose_rotation(index, Quaternion(Vector3.BACK, ARMS[bone]))


## A barra do jaleco, presa na cintura.
func _add_skirt() -> void:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.15
	cone.bottom_radius = 0.215
	cone.height = 0.16
	cone.cap_top = false
	cone.cap_bottom = false
	cone.radial_segments = 10
	cone.rings = 0
	var skirt: MeshInstance3D = MeshInstance3D.new()
	skirt.mesh = cone
	skirt.material_override = _paint(null, true)
	skirt.scale.z = 0.82
	skirt.position.y = -0.05
	_hold_on("torso").add_child(skirt)


func _hold_on(bone: String) -> Node3D:
	var hold: BoneAttachment3D = BoneAttachment3D.new()
	hold.bone_name = bone
	_skeleton.add_child(hold)
	return hold


## O mesmo desenho com a posição de repouso escrita na cor de cada vértice.
static func _with_rest(source: Mesh) -> ArrayMesh:
	if not _dressed.has(source):
		var arrays: Array = source.surface_get_arrays(0)
		var spots: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var marks: PackedColorArray = PackedColorArray()
		for spot: Vector3 in spots:
			marks.append(Color(spot.x + 0.5, spot.y, spot.z + 0.5))
		arrays[Mesh.ARRAY_COLOR] = marks
		var made: ArrayMesh = ArrayMesh.new()
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		_dressed[source] = made
	return _dressed[source]


static func _rope_paint() -> StandardMaterial3D:
	if _rope == null:
		_rope = StandardMaterial3D.new()
		_rope.albedo_color = ROPE
		_rope.roughness = 0.95
		_rope.rim_enabled = true
		_rope.rim = BodySkin.RIM
	return _rope


static func _paint(picture: Texture2D, whole: bool) -> ShaderMaterial:
	if not _cloth.has(whole):
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SHADER
		mat.set_shader_parameter("colormap", picture)
		mat.set_shader_parameter("noise", FxNoise.cloud())
		mat.set_shader_parameter("all_coat", float(whole))
		_cloth[whole] = mat
	return _cloth[whole]
