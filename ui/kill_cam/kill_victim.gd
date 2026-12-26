class_name KillVictim
extends RefCounted
## Um agente na cena de morte: o corpo do número dele, atuando a cena inteira. São duas partes
## cortadas no pescoço que fazem a mesma pose, para a cabeça poder sair de cena sozinha.

const BODIES: Dictionary[int, PackedScene] = {
	1: preload("res://agents/agent_1/agent_1.glb"),
	2: preload("res://agents/agent_2/agent_2.glb"),
	4: preload("res://agents/agent_4/agent_4.glb"),
}
## As atuações, um clipe por morte, com os quadros da cena. Os corpos têm o mesmo esqueleto.
const ACTING: PackedScene = preload("res://ui/kill_cam/acting.glb")
const LIBRARY: StringName = &"kill"
const PISTOL: PackedScene = preload("res://agents/weapons/pistol.glb")
const SLICE: Shader = preload("res://ui/kill_cam/slice.gdshader")
## Pontos do corpo parado: pescoço, barriga, peito e meio da cabeça.
const NECK: Vector3 = Vector3(0.0, 0.53, 0.0)
const BELLY: Vector3 = Vector3(0.0, 0.4, 0.09)
const CHEST: Vector3 = Vector3(0.0, 0.46, 0.09)
const HEAD: Vector3 = Vector3(0.0, 0.73, 0.0)
const SCALE: float = 1.4
const HEAD_ROUND: float = 0.25
const MEAT: Color = Color(0.62, 0.05, 0.08)
const NECK_BONE: String = "NeckTwist01"
const BELLY_BONE: String = "Waist"
const CHEST_BONE: String = "Spine02"
const HEAD_BONE: String = "Head"
## Começo do nome dos ossos do braço, depois do lado.
const ARM_BONES: Array[String] = [
	"Upperarm", "Forearm", "Elbow", "Hand", "Index", "Mid", "Pinky", "Ring", "Thumb"
]
## No raio X, um fêmur entre cada par de juntas, dos dois lados.
const LIMBS: Array[Vector2i] = [
	Vector2i(0, 1),
	Vector2i(1, 2),
	Vector2i(3, 4),
	Vector2i(4, 5),
]
const JOINTS: Array[String] = ["Upperarm", "Forearm", "Hand", "Thigh", "Calf", "Foot"]
## A palma da mão direita no corpo parado, de braço aberto.
const PALM: Vector3 = Vector3(-0.36, 0.53, 0.0)
const EYE: Vector3 = Vector3(0.062, 0.735, 0.185)

## As malhas com a posição de descanso e o braço marcados em cada ponto, para cortar em qualquer
## pose.
static var _marked: Dictionary[Mesh, ArrayMesh] = {}

var low: Node3D
var high: Node3D

var _stage: Node3D
var _number: int = 1
var _skins: Array[ShaderMaterial] = []
var _low_skins: Array[ShaderMaterial] = []
var _players: Array[AnimationPlayer] = []
var _skeletons: Array[Skeleton3D] = []
var _bones: Array[MeshInstance3D] = []


func _init(stage: Node3D, number: int, clip: StringName) -> void:
	_stage = stage
	_number = number
	low = _part({"to_y": NECK.y})
	_low_skins = _skins.duplicate()
	high = _part({"from_y": NECK.y})
	act(clip)


func act(clip: StringName) -> void:
	for player: AnimationPlayer in _players:
		player.play(LIBRARY + "/" + clip)
	step(0)


## A pose deste quadro da cena.
func step(frame: int) -> void:
	for player: AnimationPlayer in _players:
		if player.is_playing() or player.current_animation:
			player.seek(minf(frame / 60.0, player.current_animation_length - 0.001), true)


func halves() -> Array[Node3D]:
	return [low, high]


## Onde está agora, no palco, um ponto do corpo parado.
func spot(bone: String, at: Vector3) -> Vector3:
	var skeleton: Skeleton3D = _skeletons[0]
	var index: int = skeleton.find_bone(bone)
	var local: Vector3 = skeleton.get_bone_global_rest(index).affine_inverse() * at
	return skeleton.global_transform * (skeleton.get_bone_global_pose(index) * local)


func neck() -> Vector3:
	return spot(NECK_BONE, NECK)


func belly() -> Vector3:
	return spot(BELLY_BONE, BELLY)


func head() -> Vector3:
	return spot(HEAD_BONE, HEAD)


## O corpo todo noutro lugar do palco, virado para lá.
func place(at: Vector3, turn: float) -> void:
	for half: Node3D in halves():
		half.position = at
		half.rotation.y = turn


## Um nó que anda com o osso, posto num ponto do corpo parado.
func pin(bone: String, at: Vector3, part: int = 0) -> Node3D:
	var skeleton: Skeleton3D = _skeletons[part]
	var socket: BoneAttachment3D = BoneAttachment3D.new()
	skeleton.add_child(socket)
	socket.bone_name = bone
	var node: Node3D = Node3D.new()
	socket.add_child(node)
	var rest: Transform3D = skeleton.get_bone_global_rest(skeleton.find_bone(bone))
	node.transform = rest.affine_inverse() * Transform3D(Basis(), at)
	return node


## A cabeça solta: para de atuar e gira em torno dela mesma, não dos pés.
func loose_head(at: Vector3) -> Node3D:
	var pivot: Node3D = Node3D.new()
	pivot.set_meta(KillStage.ROUND, HEAD_ROUND)
	_stage.add_child(pivot)
	pivot.position = at
	_players[1].stop()
	_skeletons[1].reset_bone_poses()
	high.reparent(pivot, false)
	high.transform = Transform3D(Basis(), -HEAD * SCALE)
	high.visible = true
	return pivot


## Só o braço direito, inteiro, para quando o resto do corpo está achatado.
func free_arm() -> Node3D:
	var arm: Node3D = _part({"right_arm": 2})
	_players[-1].play(_players[0].current_animation)
	for mat: ShaderMaterial in _low_skins:
		mat.set_shader_parameter("right_arm", 1)
	return arm


## Quanto do corpo, dos pés para cima, ainda está fora da boca.
func swallow_to(height: float) -> void:
	for mat: ShaderMaterial in _low_skins:
		mat.set_shader_parameter("to_y", height)


## Achatado, ele não faz sombra em si mesmo.
func squash(amount: Vector3) -> void:
	for half: Node3D in halves():
		half.scale = amount
		for node: Node in half.find_children("*", "GeometryInstance3D", true, false):
			(node as GeometryInstance3D).cast_shadow = (
				GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			)


func burn(color: Color) -> void:
	_paint("burn", color)


func crumble(amount: float) -> void:
	_paint("ash", amount)


## O pescoço aberto: carne e espinha no corpo, e um pedaço dela pendurado na cabeça.
func open_neck() -> void:
	_paint("cut_soak", 1.0)
	_paint("inside", MEAT)
	_dress_cut(pin(NECK_BONE, NECK), 1.0)
	_dress_cut(pin(HEAD_BONE, NECK, 1), -1.0)


func open_belly(at: Vector2, size: float, bleeds: bool) -> void:
	_paint("hole_at", at)
	_paint("hole", size)
	_paint("soak", float(bleeds))
	if bleeds:
		_paint("inside", MEAT)


## O clarão atravessa a roupa e mostra o esqueleto.
func xray(on: bool) -> void:
	if on and _bones.is_empty():
		_build_bones()
	_paint("xray", on)
	for bone: MeshInstance3D in _bones:
		bone.visible = on
	if on:
		_pose_bones()


## Os ossos sem a luz do raio X, parados na pose deste quadro.
func bare_bones(on: bool) -> void:
	if _bones.is_empty():
		_build_bones()
	for bone: MeshInstance3D in _bones:
		var mat: ShaderMaterial = bone.material_override as ShaderMaterial
		mat.set_shader_parameter("glow", Color.BLACK)
		bone.visible = on
	_pose_bones()


func hold_pistol() -> void:
	var gun: Node3D = PISTOL.instantiate()
	var socket: BoneAttachment3D = BoneAttachment3D.new()
	_skeletons[0].add_child(socket)
	socket.bone_name = "R_Hand"
	gun.transform = Transform3D(
		Basis(Vector3(0.0, 0.0, 1.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, -1.0, 0.0)),
		Vector3(-0.0096, 0.0651, -0.0299)
	)
	socket.add_child(gun)


func _paint(what: String, amount: Variant) -> void:
	for mat: ShaderMaterial in _skins:
		mat.set_shader_parameter(what, amount)


## `size` negativo pendura para baixo.
func _dress_cut(on: Node3D, size: float) -> void:
	var flesh: MeshInstance3D = KillGore.piece(KillGore.MEAT, 0.6)
	flesh.scale = Vector3(1.05, 0.45, 1.1) * absf(size)
	on.add_child(flesh)
	var spine: MeshInstance3D = KillGore.piece(KillGore.SPINE, 0.5)
	spine.scale = Vector3.ONE * 0.75 * absf(size)
	spine.position.y = 0.055 * size
	on.add_child(spine)


func _build_bones() -> void:
	for kind: String in [KillGore.SKULL, KillGore.RIBS]:
		_bones.append(KillGore.piece(kind, 0.0))
	for i: int in LIMBS.size() * 2:
		_bones.append(KillGore.piece(KillGore.FEMUR, 0.0))
	for bone: MeshInstance3D in _bones:
		var mat: ShaderMaterial = bone.material_override as ShaderMaterial
		mat.set_shader_parameter("glow", Color(0.75, 0.95, 1.0) * 1.05)
		_skeletons[0].add_child(bone)


## Cada osso no lugar dele, na pose deste quadro.
func _pose_bones() -> void:
	_bones[0].transform = _turned(HEAD_BONE, Vector3(0.0, 0.79, 0.0), 0.86)
	_bones[1].transform = _turned(CHEST_BONE, Vector3(0.0, 0.45, 0.0), 0.72)
	var next: int = 2
	for side: String in ["L_", "R_"]:
		for limb: Vector2i in LIMBS:
			var from: Vector3 = _joint(side + JOINTS[limb.x])
			var to: Vector3 = _joint(side + JOINTS[limb.y])
			var along: Vector3 = to - from
			var bone: MeshInstance3D = _bones[next]
			bone.position = (from + to) * 0.5
			var turn: Quaternion = Quaternion(Vector3.UP, along.normalized())
			bone.basis = Basis(turn).scaled_local(Vector3(0.5, along.length() / 0.44, 0.5))
			next += 1


## Um ponto do corpo parado levado pelo osso, com o giro dele.
func _turned(bone: String, at: Vector3, size: float) -> Transform3D:
	var index: int = _skeletons[0].find_bone(bone)
	var rest: Transform3D = _skeletons[0].get_bone_global_rest(index)
	var now: Transform3D = _skeletons[0].get_bone_global_pose(index) * rest.affine_inverse()
	return now * Transform3D(Basis().scaled(Vector3.ONE * size), at)


func _joint(bone: String) -> Vector3:
	return _skeletons[0].get_bone_global_pose(_skeletons[0].find_bone(bone)).origin


## Uma cópia do corpo que só mostra o que está dentro destes cortes.
func _part(cuts: Dictionary[String, Variant]) -> Node3D:
	var holder: Node3D = Node3D.new()
	_stage.add_child(holder)
	var model: Node3D = BODIES.get(_number, BODIES[1]).instantiate()
	model.scale = Vector3.ONE * SCALE
	holder.add_child(model)
	var player: AnimationPlayer = (
		model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.add_animation_library(LIBRARY, _acting())
	_players.append(player)
	_skeletons.append(model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D)
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		var source: BaseMaterial3D = mesh.get_active_material(0) as BaseMaterial3D
		var skin: Texture2D = source.albedo_texture if source else null
		# Quem não tem corpo próprio usa o do 1, com a pintura do número dele.
		if mesh.name.begins_with("agente") and skin and Patron.SKINS.has(_number):
			skin = load(Patron.SKINS[_number]) as Texture2D
		var mat: ShaderMaterial = ShaderMaterial.new()
		mat.shader = SLICE
		mat.set_shader_parameter("skin", skin)
		if source:
			mat.set_shader_parameter("relief", source.normal_texture)
			mat.set_shader_parameter("finish", source.roughness_texture)
		for cut: String in cuts:
			mat.set_shader_parameter(cut, cuts[cut])
		mesh.mesh = _with_rest(mesh, _skeletons[-1])
		mesh.material_override = mat
		_skins.append(mat)
	return holder


## Por osso da pele: -1 é braço direito, 1 é esquerdo, 0 é o resto.
static func _arm_sides(skin: Skin, skeleton: Skeleton3D) -> PackedFloat32Array:
	var sides: PackedFloat32Array = PackedFloat32Array()
	for i: int in skin.get_bind_count():
		var bone: String = skin.get_bind_name(i)
		if bone.is_empty():
			bone = skeleton.get_bone_name(skin.get_bind_bone(i))
		var is_arm: bool = ARM_BONES.any(
			func(start: String) -> bool: return bone.substr(2).begins_with(start)
		)
		sides.append((-1.0 if bone.begins_with("R_") else 1.0) if is_arm else 0.0)
	return sides


static func _acting() -> AnimationLibrary:
	var scene: Node = ACTING.instantiate()
	var player: AnimationPlayer = (
		scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	)
	var library: AnimationLibrary = player.get_animation_library(&"")
	scene.free()
	return library


static func _with_rest(from: MeshInstance3D, skeleton: Skeleton3D) -> ArrayMesh:
	var mesh: Mesh = from.mesh
	if _marked.has(mesh):
		return _marked[mesh]
	var sides: PackedFloat32Array = _arm_sides(from.skin, skeleton)
	var copy: ArrayMesh = ArrayMesh.new()
	for i: int in mesh.get_surface_count():
		var data: Array = mesh.surface_get_arrays(i)
		var points: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = data[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = data[Mesh.ARRAY_WEIGHTS]
		var each: int = bones.size() / points.size()
		var marks: PackedFloat32Array = PackedFloat32Array()
		for k: int in points.size():
			var arm: float = 0.0
			for b: int in range(k * each, (k + 1) * each):
				arm += weights[b] * sides[bones[b]]
			marks.append_array([points[k].x, points[k].y, points[k].z, arm])
		data[Mesh.ARRAY_CUSTOM0] = marks
		var flags: int = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		flags |= mesh.surface_get_format(i) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		copy.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, data, [], {}, flags)
	_marked[mesh] = copy
	_marked[copy] = copy
	return copy
