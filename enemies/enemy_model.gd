class_name EnemyModel
extends Node3D
## Corpo animado do inimigo. Só observa o inimigo e escolhe a pose; nenhuma regra mora aqui.

const TICK: float = 1.0 / 60.0
## Marcos dos golpes, em segundos: todo golpe tem o mesmo formato nos modelos.
const READY: float = 1.0
const HIT: float = 1.1
const END: float = 2.1
const FADE: float = 0.1
const MOVING_SPEED: float = 0.25
## Troca de andar mais macia que a de golpe.
const GAIT_FADE: float = 0.18
## Quanto da velocidade nova entra por quadro, e o maior passo que não é um salto de lugar.
const DRIFT: float = 0.3
const LEAP: float = 0.4
## Quanto o corpo vira por quadro para quem encara; e o pé que pisa enquanto vira, em metros.
const FACE_TURN: float = 0.2
const FACE_STEP: float = 0.35
## Ossos que desfazem o giro do quadril, e os que olham quando o corpo inteiro vai para o lado.
const TORSO: Array[String] = ["Waist", "Spine01", "Spine02"]
const NECK: Array[String] = ["NeckTwist01", "Head"]
const NECK_LIMIT: float = 1.2
const WARM: Color = Color(0.95, 0.12, 0.08, 0.5)
const MUTATED: Color = Color(0.55, 0.15, 0.85, 0.22)
## O corpo fica no chão por este tempo e afunda.
const CORPSE_TIME: float = 1.6
const SINK_TIME: float = 0.7
## Quem morre se vira para o golpe e é jogado para trás, em metros.
const FALL_TURN: float = 0.12
const FALL_PUSH: float = 0.45
## Tranco de um acerto, em radianos por quadro, e a altura de quem o leva inteiro.
const HIT_KICK: float = 0.075
const LIGHT_BODY: float = 1.7
## Quanto do corpo caído acompanha o giro por quadro.
const LIE_TURN: float = 0.2
## O braço que segura a placa, para onde o cotovelo abre, e quanto a mão chega por quadro.
const SHIELD_ARM: Array[String] = ["L_Upperarm", "L_Forearm", "L_Hand"]
const ELBOW: Vector3 = Vector3(0.8, -0.6, -0.2)
const GRAB: float = 0.08
## Osso do meio do tronco de quem anda em dois pés.
const MIDDLE: String = "Spine01"

var enemy: EnemyCube

var _anim: AnimationPlayer
var _clip: StringName = &""
var _time: float = 0.0
var _walk: EnemyWalk
## Velocidade medida pelo lugar em que o corpo está, não pela que ele queria.
var _drift: Vector3 = Vector3.ZERO
var _was_at: Vector3 = Vector3.ZERO
var _yaw: float = 0.0
var _turned: float = 0.0
var _startled: bool = false
var _tempo: float = 1.0
var _meshes: Array[MeshInstance3D] = []
var _tint: StandardMaterial3D = StandardMaterial3D.new()
var _body: Node3D
var _rig: Node3D
var _skeleton: Skeleton3D
var _middle: int = 0
var _rig_pose: Basis
var _sway: BodySway = BodySway.new()
var _last_push: Vector3 = Vector3.ZERO
## O Meteoro acertou: o clarão cobre o tombo, e a cena acaba antes de o corpo sumir.
var _flattened: bool = false
var _cube: MeshInstance3D
var _base_height: float = 1.0
## Quadros desde que caiu, e quanto virou para cair de costas para o golpe.
var _down_for: int = 0
var _lie_goal: float = 0.0
var _lie: float = 0.0
## De 0 a 1: quanto a mão esquerda já está na alça da placa.
var _hold: float = 0.0
## Onde o corpo é desenhado no mundo lento.
var _shown: Vector3 = Vector3.ZERO


func setup(new_enemy: EnemyCube) -> EnemyModel:
	enemy = new_enemy
	name = "Model"
	return self


## Ponto da animação de golpe para o quadro atual do ataque.
static func strike_time(attack: AttackData, frame: float) -> float:
	var at: float = frame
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
	_sway.give = clampf(LIGHT_BODY / _base_height, 0.3, 1.0)
	_rig = enemy.stats.model.instantiate()
	_rig_pose = Basis(Vector3.UP, PI).scaled(Vector3.ONE * enemy.stats.model_scale)
	_rig.basis = _rig_pose
	add_child(_rig)
	_anim = _rig.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_skeleton = _rig.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_middle = _skeleton.find_bone(MIDDLE)
	_walk = EnemyWalk.new(enemy.stats.gaits, enemy.stats.model_scale, _middle >= 0)
	_tempo = lerpf(0.88, 1.12, _walk.phase)
	_was_at = enemy.global_position
	_shown = _was_at
	_yaw = _body.rotation.y
	enemy.woke.connect(func() -> void: _startled = true)
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for node: Node in _rig.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
		BodySkin.wear(node as MeshInstance3D, enemy.stats.model_tint)
	if _middle < 0:
		_middle = _central_bone()
	var life: Damageable = enemy.get_node("Damageable") as Damageable
	life.downed.connect(_on_downed)
	life.died.connect(_on_died)
	life.damaged.connect(_on_damaged)
	_follow()


func clip() -> StringName:
	return _clip


## O andar de agora; nulo se está parado ou fazendo outra coisa.
func gait() -> GaitData:
	return _walk.gait


## De 0 a 1 dentro do passo.
func stride() -> float:
	return _walk.phase


## De onde sai o tiro, na pose de agora.
func muzzle() -> Vector3:
	var bone: int = _skeleton.find_bone(enemy.stats.muzzle_bone)
	if bone < 0:
		return middle()
	var local: Vector3 = _skeleton.get_bone_global_rest(bone).affine_inverse() * enemy.stats.muzzle
	return _skeleton.to_global(_skeleton.get_bone_global_pose(bone) * local)


## O meio do tronco, na pose de agora.
func middle() -> Vector3:
	return _skeleton.to_global(_skeleton.get_bone_global_pose(_middle).origin)


## A nuca, na pose de agora; quem não tem pescoço dá o meio do tronco.
func nape() -> Vector3:
	var bone: int = _skeleton.find_bone(NECK[0])
	if bone < 0:
		return middle()
	return _skeleton.to_global(_skeleton.get_bone_global_pose(bone).origin)


## Puxão para este lado: balança o corpo e não fere.
func tug(way: Vector3) -> void:
	_sway.kick(way, HIT_KICK)


## Esqueleto de muitas patas não tem nome de coluna: vale o osso mais perto do meio do corpo.
func _central_bone() -> int:
	var center: Vector3 = _meshes[0].get_aabb().get_center()
	var best: int = 0
	var nearest: float = INF
	for bone: int in _skeleton.get_bone_count():
		var far: float = _skeleton.get_bone_global_rest(bone).origin.distance_to(center)
		if far < nearest:
			best = bone
			nearest = far
	return best


func _physics_process(_delta: float) -> void:
	if get_tree().paused and not enemy.mutation.is_roaring():
		return
	_measure()
	_follow()
	_choose()
	_lean()
	_untwist()
	_hold_shield()
	_paint()


## A esquerda segura a placa e a direita fica livre para bater. Caído, ele larga.
func _hold_shield() -> void:
	if enemy.plate == null or _skeleton.find_bone(SHIELD_ARM[2]) < 0:
		return
	_hold = move_toward(_hold, 1.0 if enemy.is_alive() else 0.0, GRAB)
	if _hold > 0.0:
		var grip: Vector3 = _skeleton.to_local(enemy.plate.grip())
		BoneTurn.reach(_skeleton, SHIELD_ARM, grip, ELBOW, _hold)


func _measure() -> void:
	var moved: Vector3 = enemy.global_position - _was_at
	_was_at = enemy.global_position
	moved.y = 0.0
	if moved.length() < LEAP:
		_drift = _drift.lerp(moved / TICK, DRIFT)


func _follow() -> void:
	var down: bool = enemy.life.is_fallen()
	_lie = lerp_angle(_lie, _lie_goal if down else 0.0, LIE_TURN)
	var before: float = _yaw
	var snaps: bool = down or enemy.stats.turn_deg > 0.0
	_yaw = _body.rotation.y if snaps else lerp_angle(_yaw, _body.rotation.y, FACE_TURN)
	_turned = lerpf(_turned, absf(angle_difference(before, _yaw)) / TICK, DRIFT)
	rotation.y = _yaw + _lie + _walk.twist
	position = Vector3.ZERO
	if down or enemy.fall.is_rising():
		position = enemy.drop.offset(0.0 if down else enemy.fall.rise_progress())
	# No mundo lento o corpo anda aos trancos, e o desenho desliza entre um e outro.
	_shown = _shown.lerp(enemy.global_position, SlowTime.rate())
	if SlowTime.is_on() and not down:
		position += _shown - enemy.global_position
	var size: float = enemy.stats.body_size.y / _base_height * enemy.spawn_progress()
	var squash: Vector3 = Vector3.ONE.lerp(_cube.scale, 0.3)
	scale = (squash * size).maxf(0.01)


func _lean() -> void:
	_sway.step(Vector3(enemy.velocity.x, 0.0, enemy.velocity.z))
	_rig.basis = _sway.body(Basis(Vector3.UP, rotation.y)) * _rig_pose


## O quadril vai para onde anda e o tronco continua de frente para o alvo; quem corre de quatro
## vira inteiro e só olha.
func _untwist() -> void:
	if absf(_walk.twist) < 0.01 or _skeleton.find_bone(MIDDLE) < 0 or enemy.life.is_fallen():
		return
	var whole: bool = _walk.gait != null and _walk.gait.whole
	var bones: Array[String] = NECK if whole else TORSO
	var back: float = clampf(-_walk.twist, -NECK_LIMIT, NECK_LIMIT) if whole else -_walk.twist
	for bone: String in bones:
		BoneTurn.turn(_skeleton, bone, Quaternion(Vector3.UP, back / bones.size()))


func _choose() -> void:
	var walks: bool = false
	if enemy.life.is_fallen():
		_down_for += 1
		_lie_down()
	elif enemy.fall.is_rising():
		_play(&"rise", _anim.get_animation(&"rise").length * enemy.fall.rise_progress())
	elif enemy.mutation.is_roaring():
		_loop(&"roar", TICK)
	elif enemy.is_kneeling():
		_loop(&"kneel", TICK)
	elif enemy.is_staggered():
		_loop(&"hurt", TICK)
	elif enemy.is_eating():
		_play(&"slam", READY + 0.55 * (0.5 + 0.5 * sin(SimClock.now() * 0.16)))
	elif enemy.casting:
		_play(&"cast", READY * (0.75 + 0.25 * sin(SimClock.now() * 0.12)))
	elif enemy.execution.is_striking():
		_play(_strike_clip(), HIT * enemy.execution.progress())
	elif enemy.is_attacking():
		_play(_strike_clip(), strike_time(enemy.attack, enemy.attack_frame() + SlowTime.fraction()))
	else:
		walks = _roam()
	if not walks:
		_walk.rest()


## Livre: anda, se assusta com quem viu, dorme ou espera. Verdadeiro se está andando.
func _roam() -> bool:
	var pace: float = _drift.length()
	if pace > MOVING_SPEED or _turned * FACE_STEP > MOVING_SPEED:
		_startled = false
		var front: Vector3 = Basis(Vector3.UP, _yaw) * Vector3.FORWARD
		var angle: float = front.signed_angle_to(_drift, Vector3.UP) if pace > 0.05 else 0.0
		_walk.step(maxf(pace, _turned * FACE_STEP), angle, scale.y, _length)
		_play(_walk.gait.clip, _walk.phase * _length(_walk.gait.clip), GAIT_FADE)
		return true
	if _startled and not enemy.asleep:
		if _clip == &"notice" and _time + TICK >= _length(&"notice"):
			_startled = false
		_play(&"notice", _time + TICK if _clip == &"notice" else 0.0)
	elif enemy.asleep and enemy.tactics.dozes():
		_loop(&"sleep", TICK * _tempo, _walk.phase)
	else:
		_loop(enemy.stats.model_idle, TICK * _tempo, _walk.phase)
	return false


func _length(of: StringName) -> float:
	return _anim.get_animation(of).length


## Cai como quem morre e fica se debatendo no chão.
func _lie_down() -> void:
	var time: float = _down_for * TICK
	if time < _anim.get_animation(&"death").length:
		_play(&"death", time)
	else:
		_loop(&"fallen", TICK)


func _strike_clip() -> StringName:
	if not enemy.stats.model_strike.is_empty():
		return enemy.stats.model_strike
	if enemy.attack.tracks_target:
		return &"pounce"
	return &"lunge" if enemy.attack.lane_width > 0.0 else &"slam"


func _loop(new_clip: StringName, step: float, start: float = 0.0) -> void:
	var length: float = _length(new_clip)
	_play(
		new_clip,
		fmod(_time + step * SlowTime.rate(), length) if _clip == new_clip else start * length
	)


func _play(new_clip: StringName, time: float, fade: float = FADE) -> void:
	if _clip != new_clip:
		_clip = new_clip
		_anim.play(new_clip, fade)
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


func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	_flattened = hit.death == AttackData.Death.METEOR
	_last_push = Vector3(direction.x, 0.0, direction.z).normalized()
	_sway.kick(direction, HIT_KICK)


func _on_downed() -> void:
	_down_for = 0
	var way: Vector3 = enemy.drop.toward
	_lie_goal = wrapf(atan2(way.x, way.z) - _body.rotation.y, -PI, PI)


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
	if _flattened:
		_rig.basis = _rig_pose
		_play(&"death", _length(&"death"), 0.0)
		return
	if _down_for > 0:
		_anim.play(&"finished", 0.06)
	else:
		_anim.play(&"death", 0.06)
		_throw_back()
	var tween: Tween = create_tween()
	tween.tween_interval(CORPSE_TIME)
	tween.tween_property(self, "position:y", position.y - 0.9 * scale.y, SINK_TIME)
	tween.tween_callback(queue_free)


## Cai de costas para longe do golpe, não sempre para o mesmo lado.
func _throw_back() -> void:
	var tween: Tween = create_tween().set_parallel()
	tween.tween_property(_rig, "basis", _rig_pose, FALL_TURN)
	if _last_push == Vector3.ZERO:
		return
	var away: float = atan2(_last_push.x, _last_push.z)
	var turn: float = rotation.y + wrapf(away - rotation.y, -PI, PI)
	tween.tween_property(self, "rotation:y", turn, FALL_TURN)
	var spot: Vector3 = position + _last_push * FALL_PUSH * _sway.give
	tween.tween_property(self, "position:x", spot.x, 0.3).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "position:z", spot.z, 0.3).set_ease(Tween.EASE_OUT)
