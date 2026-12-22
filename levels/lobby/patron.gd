class_name Patron
extends Node3D
## Um agente de folga no clube: conversa, bebe, fuma, serve ou toca. Só enfeite.

enum Activity { TALK, DRINK, SMOKE, PIANO, BASS, DRUMS, SAX, BARTEND }

const MODEL: PackedScene = preload("res://levels/lobby/club_agent.glb")
const PROPS: String = "res://levels/lobby/props/%s.glb"
const MODEL_SCALE: float = 1.4
## Os laços dos músicos têm 57 quadros; duas batidas da música têm um pouco mais.
const MUSIC_PACE: float = 0.95 / (120.0 / 126.0)
const FADE: float = 0.25
const RIM: float = 0.45
## O que está na mão: direção dos dedos para a frente, polegar para cima.
const GRIP_BASIS: Basis = Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
const GRIP: Vector3 = Vector3(-0.01, 0.065, -0.03)
const CLIPS: Dictionary[Activity, String] = {
	Activity.TALK: "sit_talk",
	Activity.DRINK: "sit_drink",
	Activity.SMOKE: "sit_smoke",
	Activity.PIANO: "piano",
	Activity.BASS: "bass",
	Activity.DRUMS: "drums",
	Activity.SAX: "sax",
	Activity.BARTEND: "bartend",
}
const SKINS: Dictionary[int, String] = {
	2: "res://agents/agent_2/agent_2_agente_1_basecolor.jpg",
	3: "res://agents/agent_3/agent_3_skin.jpg",
	4: "res://agents/agent_4/agent_4_agente_1_basecolor.jpg",
	5: "res://agents/agent_5/agent_5_skin.jpg",
}

static var _skins: Dictionary[int, StandardMaterial3D] = {}

@export var tag: String = "1C"
@export var activity: Activity = Activity.TALK
## Sentado num banco, em vez de em pé.
@export var seated: bool = true
## Altura do assento acima do banco comum: o balcão pede um banco alto.
@export var seat_lift: float = 0.0

var _cheer_left: float = 0.0
var _clip: String = ""
var _model: Node3D
var _skeleton: Skeleton3D
var _player: AnimationPlayer


func _ready() -> void:
	_model = MODEL.instantiate() as Node3D
	_model.scale = Vector3.ONE * MODEL_SCALE
	_model.rotation.y = PI
	_model.position.y = seat_lift
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_dress(tag.left(1).to_int())
	var phase: float = float(tag.hash() % 1000) / 1000.0
	_clip = CLIPS[activity]
	if activity == Activity.TALK and phase > 0.5:
		_clip = "sit_listen"
	for clip: String in _player.get_animation_list():
		_player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_player.play(_clip)
	if _plays_music():
		_player.speed_scale = MUSIC_PACE
	_player.advance(0.0)
	_build_props()
	if not _plays_music():
		_player.seek(phase * _player.current_animation_length, true)
	if seated:
		_place("bar_stool" if seat_lift > 0.0 else "stool")
	_block()


## Comemora por alguns segundos.
func cheer(seconds: float) -> void:
	_cheer_left = seconds
	_player.play("sit_cheer" if seated else "cheer", FADE)


func _process(delta: float) -> void:
	if _cheer_left <= 0.0:
		return
	_cheer_left -= delta
	if _cheer_left <= 0.0:
		_player.play(_clip, FADE)


func _plays_music() -> bool:
	return activity in [Activity.PIANO, Activity.BASS, Activity.DRUMS, Activity.SAX]


func _dress(number: int) -> void:
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		for i: int in mesh.mesh.get_surface_count():
			var mat: StandardMaterial3D = mesh.mesh.surface_get_material(i) as StandardMaterial3D
			if mat and mat.albedo_texture:
				mesh.set_surface_override_material(i, _skin_of(number, mat))


func _skin_of(number: int, base: StandardMaterial3D) -> StandardMaterial3D:
	if not _skins.has(number):
		var mat: StandardMaterial3D = base.duplicate() as StandardMaterial3D
		if SKINS.has(number):
			mat.albedo_texture = load(SKINS[number]) as Texture2D
		mat.rim_enabled = true
		mat.rim = RIM
		mat.rim_tint = 0.2
		_skins[number] = mat
	return _skins[number]


func _build_props() -> void:
	match activity:
		Activity.DRINK:
			_hold("R_Hand", "glass")
		Activity.SMOKE:
			var cigar: Node3D = _hold("R_Hand", "cigar")
			var smoke: CPUParticles3D = _smoke()
			smoke.position.z = -0.09
			cigar.add_child(smoke)
		Activity.BARTEND:
			_hold("L_Hand", "glass")
		Activity.PIANO:
			_place("piano", Vector3(0.0, 0.0, -0.24))
		Activity.BASS:
			_place("bass", Vector3(0.0, 0.0, -0.24)).rotation.z = 0.2
		Activity.DRUMS:
			_place("drums", Vector3(0.0, 0.0, -0.2))
			_hold("R_Hand", "stick")
			_hold("L_Hand", "stick")
		Activity.SAX:
			_wear("Spine02", "sax", Vector3(0.0, 0.32, -0.3))


func _prop(prop: String) -> Node3D:
	return (load(PROPS % prop) as PackedScene).instantiate() as Node3D


func _place(prop: String, at: Vector3 = Vector3.ZERO) -> Node3D:
	var node: Node3D = _prop(prop)
	node.position = at
	add_child(node)
	return node


func _attach(bone: String) -> BoneAttachment3D:
	var joint: BoneAttachment3D = BoneAttachment3D.new()
	joint.bone_name = bone
	_skeleton.add_child(joint)
	return joint


## As peças já estão em metros; o corpo é aumentado, então a mão desfaz a escala.
func _hold(bone: String, prop: String) -> Node3D:
	var node: Node3D = _prop(prop)
	node.transform = Transform3D(GRIP_BASIS.scaled(Vector3.ONE / MODEL_SCALE), GRIP)
	_attach(bone).add_child(node)
	return node


## Preso ao corpo: `at` é o lugar visto do agente, na primeira pose.
func _wear(bone: String, prop: String, at: Vector3) -> void:
	var node: Node3D = _prop(prop)
	var pose: Transform3D = _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))
	var joint: Transform3D = _skeleton.global_transform * pose
	node.transform = joint.affine_inverse() * (global_transform * Transform3D(Basis(), at))
	_attach(bone).add_child(node)


## Poucas partículas, que sobem devagar e somem.
func _smoke() -> CPUParticles3D:
	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 0.05
	mesh.height = 0.1
	mesh.radial_segments = 8
	mesh.rings = 4
	mesh.material = GasFx.material(Color(0.8, 0.8, 0.78, 0.2))
	var puff: CPUParticles3D = CPUParticles3D.new()
	puff.mesh = mesh
	puff.amount = 6
	puff.lifetime = 2.4
	puff.preprocess = 2.4
	puff.direction = Vector3.UP
	puff.spread = 12.0
	puff.gravity = Vector3.ZERO
	puff.initial_velocity_min = 0.35
	puff.initial_velocity_max = 0.5
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(0.6, 1.0))
	curve.add_point(Vector2(1.0, 0.0))
	puff.scale_amount_curve = curve
	return puff


## Ninguém atravessa um cliente.
func _block() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.8, 1.4, 0.8)
	shape.shape = box
	shape.position.y = 0.7
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(shape)
	add_child(body)
