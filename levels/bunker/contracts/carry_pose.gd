class_name CarryPose
extends Node3D
## Quem leva o tonel nas costas: curvado, com as duas mãos nas correias e sem arma à vista.
## Só desenho, por cima da animação do quadro.

const SPINE: Array[String] = ["Waist", "Spine01", "Spine02"]
const BACK: String = "Spine02"
const HEAD: String = "Head"
const LEFT: Array[String] = ["L_Upperarm", "L_Forearm", "L_Hand"]
const RIGHT: Array[String] = ["R_Upperarm", "R_Forearm", "R_Hand"]
## Curvatura de cada osso do tronco, e quanto a cabeça volta a olhar para a frente.
const BEND: float = 0.19
const LOOK_UP: float = 0.42
## Onde a mão segura a correia, a partir do osso de cima do tronco. Esquerda é +X, frente é +Z.
const GRIP: Vector3 = Vector3(0.1, 0.0, 0.17)
const ELBOW: Vector3 = Vector3(0.7, -0.7, 0.1)
## O meio do tonel, em metros, a partir do mesmo osso, e para onde aponta a tampa.
const LOAD_AT: Vector3 = Vector3(0.0, 0.2, -0.5)
const LOAD_UP: Vector3 = Vector3(-0.5, 0.72, 0.5)
const STRAP_WIDE: float = 0.07
const STRAP: Color = Color(0.5, 0.47, 0.43)

var _agent: AgentCube
var _load: Node3D
var _skeleton: Skeleton3D
var _gun: Node3D
var _straps: Array[MeshInstance3D] = []


func setup(agent: AgentCube, load_body: Node3D) -> CarryPose:
	_agent = agent
	_load = load_body
	# Depois do corpo animado, senão a animação desfaz a pose.
	process_physics_priority = 6
	return self


func _ready() -> void:
	for node: Node in _agent.get_node("Model").find_children("*", "Skeleton3D", true, false):
		_skeleton = node as Skeleton3D
	if _skeleton:
		_gun = _skeleton.get_node_or_null("Hand") as Node3D
	if _gun:
		_gun.visible = false
	var paint: StandardMaterial3D = StandardMaterial3D.new()
	paint.albedo_color = STRAP
	paint.roughness = 0.95
	for i: int in 2:
		var strap: MeshInstance3D = MeshInstance3D.new()
		var box: BoxMesh = BoxMesh.new()
		box.size = Vector3(STRAP_WIDE, 0.03, 1.0)
		box.material = paint
		strap.mesh = box
		strap.top_level = true
		add_child(strap)
		_straps.append(strap)
	_physics_process(0.0)


func _exit_tree() -> void:
	if is_instance_valid(_gun):
		_gun.visible = true


func _physics_process(_delta: float) -> void:
	if _skeleton == null:
		_load.global_position = _agent.global_position + Vector3.UP
		return
	for bone: String in SPINE:
		BoneTurn.turn(_skeleton, bone, Quaternion(Vector3.RIGHT, BEND))
	BoneTurn.turn(_skeleton, HEAD, Quaternion(Vector3.RIGHT, -LOOK_UP))
	var back: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone(BACK)).origin
	var mirror: Vector3 = Vector3(-1.0, 1.0, 1.0)
	BoneTurn.reach(_skeleton, LEFT, back + GRIP, ELBOW)
	BoneTurn.reach(_skeleton, RIGHT, back + GRIP * mirror, ELBOW * mirror)
	var turn: Basis = _skeleton.global_basis.orthonormalized()
	var up: Vector3 = (turn * LOAD_UP).normalized()
	var side: Vector3 = up.cross(turn.z).normalized()
	var at: Vector3 = _skeleton.to_global(back) + turn * LOAD_AT
	_load.global_transform = Transform3D(
		Basis(side, up, side.cross(up)), at - up * GasBarrel.TALL * 0.5
	)
	for i: int in 2:
		var flip: Vector3 = Vector3(1.0 if i == 0 else -1.0, 1.0, 1.0)
		var hand: Vector3 = _skeleton.to_global(back + GRIP * flip)
		var over: Vector3 = _skeleton.to_global(back) + turn * (Vector3(0.17, 0.3, -0.12) * flip)
		_stretch(_straps[i], hand, over)


func _stretch(strap: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var way: Vector3 = to - from
	strap.global_transform = Transform3D(
		Basis.looking_at(way, _agent.facing()) * Basis.from_scale(Vector3(1, 1, way.length())),
		(from + to) * 0.5
	)
