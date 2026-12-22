class_name EnemyCube
extends CharacterBody3D
## Inimigo do protótipo: persegue o agente mais perto e golpeia uma área marcada no chão.
## A área fica parada desde o aviso, e o dano só cai quando o aviso termina.

const SPARK_COLOR: Color = Color(1.0, 0.2, 0.12, 1.0)

@export var stats: EnemyStats
## Preparação = duração do aviso; alcance = raio da área.
@export var attack: AttackData

var hitstop: HitstopClock = HitstopClock.new()

var _frame: int = -1
var _center: Vector3 = Vector3.ZERO
var _already_hit: Array[Damageable] = []
var _respawn_left: int = 0
var _spawn: Vector3 = Vector3.ZERO
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _sfx_warn: AudioStreamPlayer = AudioStreamPlayer.new()
var _sfx_slam: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _body: Node3D = $Body
@onready var _shape: CollisionShape3D = $CollisionShape3D
@onready var _damageable: Damageable = $Damageable
@onready var _flash: HitFlash = $HitFlash
@onready var _warning: GroundWarning = $Warning


## Alvo vivo do time dos agentes mais perto, dentro da distância; null se não houver.
static func nearest_agent(from: Vector3, nodes: Array[Node], sight: float) -> Damageable:
	var best: Damageable = null
	var best_dist: float = sight
	for node: Node in nodes:
		var d: Damageable = node as Damageable
		if d == null or d.team != Damageable.Team.AGENT or not d.is_alive():
			continue
		var dist: float = from.distance_to(d.body().global_position)
		if dist <= best_dist:
			best = d
			best_dist = dist
	return best


func _ready() -> void:
	_spawn = global_position
	_damageable.revive(stats.max_health)
	_damageable.damaged.connect(_on_damaged)
	_damageable.died.connect(_on_died)
	_sfx_warn.stream = SfxSynth.make_warning()
	_sfx_warn.volume_db = -14.0
	add_child(_sfx_warn)
	_sfx_slam.stream = SfxSynth.make_hit()
	_sfx_slam.volume_db = -8.0
	add_child(_sfx_slam)


func is_attacking() -> bool:
	return _frame >= 0


func _physics_process(delta: float) -> void:
	if not _damageable.is_alive():
		_tick_respawn()
		return
	# O aviso não para no hitstop: dura sempre o mesmo tempo.
	if is_attacking():
		_step_attack()
	if hitstop.tick():
		return
	var wanted: Vector3 = Vector3.ZERO
	if not is_attacking():
		wanted = _chase()
	velocity = MovementMath.step_velocity(
		velocity, wanted, stats.acceleration, stats.acceleration, delta
	)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	move_and_slide()


## Velocidade desejada para perseguir; começa o golpe quando chega perto.
func _chase() -> Vector3:
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	var target: Damageable = nearest_agent(global_position, nodes, stats.sight)
	if target == null:
		return Vector3.ZERO
	var to: Vector3 = target.body().global_position - global_position
	to.y = 0.0
	if to.length() < 0.001:
		return Vector3.ZERO
	var dir: Vector3 = to.normalized()
	_body.rotation.y = atan2(-dir.x, -dir.z)
	if to.length() <= stats.attack_distance:
		_start_attack(dir)
		return Vector3.ZERO
	return dir * stats.move_speed


func _start_attack(dir: Vector3) -> void:
	_frame = 0
	_already_hit.clear()
	_center = global_position + dir * stats.area_offset
	_warning.show_at(_center, attack.reach)
	_sfx_warn.play()


func _step_attack() -> void:
	match AttackTimeline.phase_at(attack, _frame):
		AttackTimeline.Phase.STARTUP:
			var t: float = float(_frame) / attack.startup_frames
			_warning.set_progress(t)
			# Pose de aviso: estica e se ergue até o golpe.
			_body.scale = Vector3(1.0 - 0.2 * t, 1.0 + 0.45 * t, 1.0 - 0.2 * t)
		AttackTimeline.Phase.ACTIVE:
			if _frame == attack.startup_frames:
				_warning.set_progress(1.0)
				_body.scale = Vector3(1.3, 0.55, 1.3)
				_sfx_slam.play()
			_check_hits()
		AttackTimeline.Phase.RECOVERY:
			_warning.visible = false
			_body.scale = _body.scale.lerp(Vector3.ONE, 0.12)
		AttackTimeline.Phase.IDLE:
			_end_attack()
			return
	_frame += 1


func _end_attack() -> void:
	_frame = -1
	_warning.visible = false
	_body.scale = Vector3.ONE


func _check_hits() -> void:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or target.team != Damageable.Team.AGENT or not target.is_alive():
			continue
		if _already_hit.has(target):
			continue
		var pos: Vector3 = target.body().global_position
		if not AttackMath.in_arc(_center, Vector3.FORWARD, pos, attack.reach, 360.0):
			continue
		_already_hit.append(target)
		var dir: Vector3 = pos - global_position
		dir.y = 0.0
		dir = dir.normalized()
		var point: Vector3 = pos + Vector3.UP * 0.45 - dir * 0.4
		hitstop.add_frames(attack.hitstop_frames)
		target.take_hit(attack, dir, point)
		HitSpark.spawn(get_parent(), point, SPARK_COLOR)


func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	hitstop.add_frames(hit.hitstop_frames)
	velocity += direction * hit.knockback
	_flash.flash()


func _on_died() -> void:
	_end_attack()
	_respawn_left = stats.respawn_frames
	_body.visible = false
	_shape.set_deferred("disabled", true)


func _tick_respawn() -> void:
	_respawn_left -= 1
	if _respawn_left > 0:
		return
	global_position = _spawn
	velocity = Vector3.ZERO
	_body.visible = true
	_shape.set_deferred("disabled", false)
	_damageable.revive()
