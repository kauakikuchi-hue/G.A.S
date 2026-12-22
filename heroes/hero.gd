class_name Hero
extends Node3D
## Herói licenciado: a IA o controla do começo ao fim. Nada o fere; ele é a estrela.

const DROP_FRAMES: int = 34
const DROP_HEIGHT: float = 11.0
const LOOPS: Array[StringName] = [&"idle", &"run", &"bite", &"carry", &"cheer", &"fall"]
## Acima disto as pernas viram um borrão feio.
const MAX_PACE: float = 2.6

var data: HeroData
var villain: EnemyBoss
var squad: Squad
var fight: FinalFight

var _drop_left: int = DROP_FRAMES
var _wait: int = 60
var _done: bool = false
var _body: Node3D = Node3D.new()
var _anim: AnimationPlayer
var _sfx: AudioStreamPlayer3D = AudioStreamPlayer3D.new()


func setup(new_fight: FinalFight, new_data: HeroData) -> void:
	fight = new_fight
	data = new_data
	squad = fight.director.squad
	villain = fight.villain


func _ready() -> void:
	add_child(_body)
	_dress()
	_sfx.stream = SfxSynth.make_swing()
	_sfx.unit_size = 12.0
	add_child(_sfx)
	_body.position.y = DROP_HEIGHT


## Tempo de descanso: acabou a luta, resta a pose.
func celebrate() -> void:
	_done = true
	_play("cheer")


func has_landed() -> bool:
	return _drop_left <= 0


func _physics_process(delta: float) -> void:
	if _drop_left > 0:
		_drop_left -= 1
		_body.position.y = DROP_HEIGHT * float(_drop_left) / DROP_FRAMES
		if _drop_left == 0:
			_land()
		return
	if _done or not is_instance_valid(villain) or not villain.is_alive():
		_body.position.y = move_toward(_body.position.y, 0.0, delta * 12.0)
		return
	_wait = maxi(_wait - 1, 0)
	_act(delta)


## O que cada herói faz por quadro.
func _act(_delta: float) -> void:
	pass


func _land() -> void:
	_quake(0.7)
	GasFx.ring(get_parent(), global_position, 4.5, data.color)
	GasFx.ring(get_parent(), global_position, 2.8, data.accent)
	_play("idle")


func _quake(trauma: float) -> void:
	var camera: IsoCamera = get_viewport().get_camera_3d() as IsoCamera
	if camera:
		camera.add_trauma(trauma)


func _hit_villain(attack: AttackData) -> void:
	var life: Damageable = villain.get_node("Damageable")
	if not life.can_be_hit():
		return
	var dir: Vector3 = villain.global_position - global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.05 else Vector3.FORWARD
	var at: Vector3 = villain.global_position + Vector3.UP * 1.2
	life.take_hit(attack, dir, at)
	HitSpark.spawn(get_parent(), at, data.accent, 1.8)
	_quake(attack.shake_trauma)
	_sfx.play()


## Corre pelo chão, contornando paredes. Verdadeiro quando chegou.
func _run_to(spot: Vector3, speed: float, near: float, delta: float) -> bool:
	var to: Vector3 = spot - global_position
	to.y = 0.0
	if to.length() <= near:
		return true
	var step: Vector3 = to.normalized() * minf(speed * delta, to.length())
	global_position += step
	_look(step)
	_play("run")
	if _anim:
		_anim.speed_scale = minf(speed / (data.model_step * data.model_scale), MAX_PACE)
	return false


func _look(dir: Vector3) -> void:
	if Vector2(dir.x, dir.z).length() > 0.0001:
		_body.rotation.y = lerp_angle(_body.rotation.y, atan2(-dir.x, -dir.z), 0.35)


func _play(anim: StringName) -> void:
	if _anim and _anim.has_animation(anim) and _anim.current_animation != anim:
		_anim.speed_scale = 1.0
		_anim.play(anim, 0.12)


func _dress() -> void:
	if data.model:
		var model: Node3D = data.model.instantiate()
		model.scale = Vector3.ONE * data.model_scale
		model.rotation.y = PI
		_body.add_child(model)
		var found: Array[Node] = model.find_children("*", "AnimationPlayer", true, false)
		if not found.is_empty():
			_anim = found[0] as AnimationPlayer
			for loop: StringName in LOOPS:
				if _anim.has_animation(loop):
					_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
		return
	_block(Vector3(0.75, 1.0, 0.5), 1.05, data.color)
	_block(Vector3(0.55, 0.5, 0.5), 1.8, data.accent)
	_block(Vector3(0.6, 0.55, 0.45), 0.28, data.accent.darkened(0.3))


func _block(size: Vector3, height: float, tint: Color) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = height
	_body.add_child(node)
