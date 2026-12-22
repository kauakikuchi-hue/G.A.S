class_name EnemyModel
extends Node3D
## Corpo animado do inimigo. Só observa o inimigo e escolhe a pose; nenhuma regra mora aqui.

const TICK: float = 1.0 / 60.0
## Marcos dos golpes, em segundos: todo golpe tem o mesmo formato nos modelos.
const READY: float = 1.0
const HIT: float = 1.1
const END: float = 2.1
const FADE: float = 0.1
const MOVING_SPEED: float = 0.3
const WARM: Color = Color(0.95, 0.12, 0.08, 0.5)
const MUTATED: Color = Color(0.55, 0.15, 0.85, 0.22)
## O corpo fica no chão por este tempo e afunda.
const CORPSE_TIME: float = 1.6
const SINK_TIME: float = 0.7

static var _skins: Dictionary[String, BaseMaterial3D] = {}

var enemy: EnemyCube

var _anim: AnimationPlayer
var _clip: StringName = &""
var _time: float = 0.0
var _step_speed: float = 1.0
var _meshes: Array[MeshInstance3D] = []
var _tint: StandardMaterial3D = StandardMaterial3D.new()
var _body: Node3D
var _cube: MeshInstance3D
var _base_height: float = 1.0


func setup(new_enemy: EnemyCube) -> EnemyModel:
	enemy = new_enemy
	name = "Model"
	return self


## Ponto da animação de golpe para o quadro atual do ataque.
static func strike_time(attack: AttackData, frame: int) -> float:
	var at: float = float(frame)
	if at < attack.startup_frames:
		return READY * at / attack.startup_frames
	at -= attack.startup_frames
	if at < attack.active_frames:
		return lerpf(READY, HIT, at / attack.active_frames)
	at -= attack.active_frames
	return lerpf(HIT, END, clampf(at / maxf(attack.recovery_frames, 1.0), 0.0, 1.0))


func _ready() -> void:
	# O rugido continua com o jogo parado, para a câmera mostrar.
	process_mode = Node.PROCESS_MODE_ALWAYS
	_body = enemy.get_node("Body") as Node3D
	_cube = _body.get_node("Mesh") as MeshInstance3D
	_base_height = enemy.stats.body_size.y
	_step_speed = maxf(enemy.stats.model_step * enemy.stats.model_scale, 0.01)
	var rig: Node3D = enemy.stats.model.instantiate()
	rig.scale = Vector3.ONE * enemy.stats.model_scale
	rig.rotation.y = PI
	add_child(rig)
	_anim = rig.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for node: Node in rig.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
		_darken(node as MeshInstance3D)
	(enemy.get_node("Damageable") as Damageable).died.connect(_on_died)
	_follow()


func clip() -> StringName:
	return _clip


func _physics_process(_delta: float) -> void:
	if get_tree().paused and not enemy.mutation.is_roaring():
		return
	_follow()
	_choose()
	_paint()


## Um material para todos do mesmo corpo e cor: dois papéis podem dividir o modelo.
func _darken(node: MeshInstance3D) -> void:
	for surface: int in node.mesh.get_surface_count():
		var skin: BaseMaterial3D = node.mesh.surface_get_material(surface) as BaseMaterial3D
		if skin == null:
			continue
		var key: String = "%d %s" % [skin.get_instance_id(), enemy.stats.model_tint]
		if not _skins.has(key):
			var copy: BaseMaterial3D = skin.duplicate() as BaseMaterial3D
			copy.albedo_color = enemy.stats.model_tint
			copy.roughness = 0.85
			copy.metallic = 0.0
			_skins[key] = copy
		node.set_surface_override_material(surface, _skins[key])


func _follow() -> void:
	rotation.y = _body.rotation.y
	var size: float = enemy.stats.body_size.y / _base_height * enemy.spawn_progress()
	var squash: Vector3 = Vector3.ONE.lerp(_cube.scale, 0.3)
	scale = (squash * size).maxf(0.01)


func _choose() -> void:
	if enemy.mutation.is_roaring():
		_loop(&"roar", TICK)
	elif enemy.is_kneeling():
		_loop(&"kneel", TICK)
	elif enemy.is_staggered():
		_loop(&"hurt", TICK)
	elif enemy.asleep:
		_loop(&"sleep", TICK)
	elif enemy.is_eating():
		_play(&"slam", READY + 0.55 * (0.5 + 0.5 * sin(SimClock.now() * 0.16)))
	elif enemy.casting:
		_play(&"cast", READY * (0.75 + 0.25 * sin(SimClock.now() * 0.12)))
	elif enemy.is_attacking():
		_play(_strike_clip(), strike_time(enemy.attack, enemy.attack_frame()))
	else:
		var pace: float = Vector2(enemy.velocity.x, enemy.velocity.z).length()
		if pace > MOVING_SPEED:
			_loop(&"walk", TICK * pace / (_step_speed * scale.y))
		else:
			_loop(&"idle", TICK)


func _strike_clip() -> StringName:
	if not enemy.stats.model_strike.is_empty():
		return enemy.stats.model_strike
	if enemy.attack.tracks_target:
		return &"pounce"
	return &"lunge" if enemy.attack.lane_width > 0.0 else &"slam"


func _loop(new_clip: StringName, step: float) -> void:
	var length: float = _anim.get_animation(new_clip).length
	_play(new_clip, fmod(_time + step, length) if _clip == new_clip else 0.0)


func _play(new_clip: StringName, time: float) -> void:
	if _clip != new_clip:
		_clip = new_clip
		_anim.play(new_clip, FADE)
	_time = time
	_anim.seek(maxf(time - TICK, 0.0))
	_anim.advance(TICK)


## Avermelha na preparação, pisca branco pouco antes do golpe e quando apanha.
func _paint() -> void:
	for mesh: MeshInstance3D in _meshes:
		MeshFade.put(mesh, enemy.fade)
	if enemy.blinking:
		_cover(Color(1.0, 1.0, 1.0, 0.85))
	elif _cube.material_overlay:
		_cover(Color(1.0, 1.0, 1.0, 0.45))
	elif enemy.tell > 0.02:
		_cover(Color(WARM, WARM.a * enemy.tell))
	elif enemy.mutation.is_mutated():
		_cover(MUTATED)
	else:
		_cover(Color.TRANSPARENT)


func _cover(color: Color) -> void:
	_tint.albedo_color = color
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = _tint if color.a > 0.0 else null


## O inimigo some em poucos quadros; o corpo dele fica, cai e afunda.
func _on_died() -> void:
	set_physics_process(false)
	_cover(Color.TRANSPARENT)
	for mesh: MeshInstance3D in _meshes:
		MeshFade.put(mesh, 0.0)
	reparent.call_deferred(enemy.get_parent())
	_fall.call_deferred()


func _fall() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	_anim.play(&"death", 0.06)
	var tween: Tween = create_tween()
	tween.tween_interval(CORPSE_TIME)
	tween.tween_property(self, "position:y", position.y - 0.9 * scale.y, SINK_TIME)
	tween.tween_callback(queue_free)
