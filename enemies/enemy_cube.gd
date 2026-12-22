class_name EnemyCube
extends CharacterBody3D
## Inimigo do protótipo: persegue o agente mais perto e ataca uma área marcada no chão,
## em círculo (pancada) ou em faixa (investida). A área fica parada desde o aviso,
## e o dano só cai quando o aviso termina.

const SPARK_COLOR: Color = Color(1.0, 0.2, 0.12, 1.0)
## Meio corpo de um agente: a investida acerta no contato, antes de empurrar.
const AGENT_HALF: float = 0.5
const WALLS_ONLY: int = 1
const DEATH_FRAMES: int = 7
const SPAWN_FRAMES: int = 35

@export var stats: EnemyStats
## Preparação = duração do aviso; alcance = raio do círculo ou comprimento da faixa.
@export var attack: AttackData

var hitstop: HitstopClock = HitstopClock.new()

var _frame: int = -1
var _center: Vector3 = Vector3.ZERO
var _dir: Vector3 = Vector3.FORWARD
var _length: float = 0.0
var _already_hit: Array[Damageable] = []
var _death_left: int = 0
var _stagger_left: int = 0
var _spawn_left: int = SPAWN_FRAMES
var _detour_side: float = 0.0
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
		var dist: float = from.distance_to(d.body().global_position) / d.aggro
		if dist <= best_dist:
			best = d
			best_dist = dist
	return best


func _ready() -> void:
	_damageable.revive(stats.max_health)
	_damageable.extra_radius = maxf(stats.body_size.x * 0.5 - 0.5, 0.0)
	_damageable.damaged.connect(_on_damaged)
	_damageable.died.connect(_on_died)
	_apply_look()
	_sfx_warn.stream = SfxSynth.make_warning()
	_sfx_warn.volume_db = -14.0
	_sfx_warn.pitch_scale = 1.4 if _is_lane() else 1.0 / stats.body_size.x
	add_child(_sfx_warn)
	_sfx_slam.stream = SfxSynth.make_hit()
	_sfx_slam.volume_db = -8.0
	_sfx_slam.pitch_scale = 1.0 / stats.body_size.x
	add_child(_sfx_slam)


func is_attacking() -> bool:
	return _frame >= 0


func is_staggered() -> bool:
	return _stagger_left > 0


func _physics_process(delta: float) -> void:
	if not _damageable.is_alive():
		_tick_death()
		return
	if _spawn_left > 0:
		_spawn_left -= 1
		_pose(Vector3.ONE * (1.0 - float(_spawn_left) / SPAWN_FRAMES))
		return
	# O aviso não para no hitstop: dura sempre o mesmo tempo.
	if is_attacking():
		_step_attack()
	if _is_charging():
		velocity = _dir * _length / attack.active_frames * Engine.physics_ticks_per_second
		move_and_slide()
		return
	if hitstop.tick():
		return
	var wanted: Vector3 = Vector3.ZERO
	if _stagger_left > 0:
		_stagger_left -= 1
		_body.rotation.z = sin(_stagger_left * 0.9) * 0.15
		if _stagger_left == 0:
			_body.rotation.z = 0.0
	elif not is_attacking():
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
	var blocked: bool = _wall_distance(dir, to.length()) < to.length()
	if to.length() <= stats.attack_distance and not blocked:
		_start_attack(dir)
		return Vector3.ZERO
	dir = _around_wall(dir, blocked)
	_body.rotation.y = atan2(-dir.x, -dir.z)
	return dir * stats.move_speed


## Contorna a parede sempre pelo mesmo lado, até enxergar o alvo de novo.
func _around_wall(dir: Vector3, blocked: bool) -> Vector3:
	if not blocked:
		_detour_side = 0.0
		return dir
	if not is_on_wall():
		return dir
	var normal: Vector3 = get_wall_normal()
	var along: Vector3 = normal.cross(Vector3.UP).normalized()
	if _detour_side == 0.0:
		_detour_side = 1.0 if along.dot(dir) >= 0.0 else -1.0
	return (along * _detour_side - normal * 0.25).normalized()


## Distância livre até uma parede nessa direção (personagens não contam).
func _wall_distance(dir: Vector3, reach: float) -> float:
	var from: Vector3 = global_position + Vector3.UP * 0.5
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + dir * reach, WALLS_ONLY
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return reach
	var spot: Vector3 = hit["position"]
	return from.distance_to(spot)


func _is_lane() -> bool:
	return attack.lane_width > 0.0


func _is_charging() -> bool:
	return _is_lane() and AttackTimeline.phase_at(attack, _frame - 1) == AttackTimeline.Phase.ACTIVE


func _start_attack(dir: Vector3) -> void:
	_frame = 0
	_already_hit.clear()
	_dir = dir
	_body.rotation.y = atan2(-dir.x, -dir.z)
	if _is_lane():
		_center = global_position
		var free: float = _wall_distance(dir, attack.reach + 0.6)
		_length = maxf(free - stats.body_size.z * 0.5, 0.5)
		_length = minf(_length, attack.reach)
		_warning.show_lane(_center, dir, _length, attack.lane_width)
	else:
		_center = global_position + dir * stats.area_offset
		_warning.show_at(_center, attack.reach)
	_sfx_warn.play()


func _step_attack() -> void:
	match AttackTimeline.phase_at(attack, _frame):
		AttackTimeline.Phase.STARTUP:
			var t: float = float(_frame) / attack.startup_frames
			_warning.set_progress(t)
			# Pose de aviso: a pancada se ergue; a investida se abaixa e recua.
			if _is_lane():
				_pose(Vector3(1.0 + 0.2 * t, 1.0 - 0.4 * t, 1.0 + 0.2 * t))
			else:
				_pose(Vector3(1.0 - 0.2 * t, 1.0 + 0.45 * t, 1.0 - 0.2 * t))
		AttackTimeline.Phase.ACTIVE:
			if _frame == attack.startup_frames:
				_warning.set_progress(1.0)
				collision_mask = WALLS_ONLY if _is_lane() else collision_mask
				_pose(Vector3(0.75, 0.9, 1.5) if _is_lane() else Vector3(1.3, 0.55, 1.3))
				_sfx_slam.play()
			_check_hits()
		AttackTimeline.Phase.RECOVERY:
			if _frame == attack.startup_frames + attack.active_frames:
				_stop_strike()
			_body.scale = _body.scale.lerp(Vector3.ONE, 0.12)
		AttackTimeline.Phase.IDLE:
			_end_attack()
			return
	_frame += 1


func _stop_strike() -> void:
	_warning.visible = false
	collision_mask = 7
	if _is_lane():
		velocity = Vector3.ZERO


func _end_attack() -> void:
	_stop_strike()
	_frame = -1
	_pose(Vector3.ONE)


func _reaches(pos: Vector3) -> bool:
	if not _is_lane():
		return AttackMath.in_arc(_center, Vector3.FORWARD, pos, attack.reach, 360.0)
	# Na faixa, só apanha quem o corpo já alcançou.
	var step: int = _frame - attack.startup_frames + 1
	var done: float = _length * step / attack.active_frames
	var front: float = minf(done + stats.body_size.z * 0.5 + AGENT_HALF, _length)
	return AttackMath.in_lane(_center, _dir, pos, front, attack.lane_width)


func _check_hits() -> void:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or target.team != Damageable.Team.AGENT or not target.can_be_hit():
			continue
		if _already_hit.has(target):
			continue
		var pos: Vector3 = target.body().global_position
		if not _reaches(pos):
			continue
		_already_hit.append(target)
		var dir: Vector3 = pos - global_position
		dir.y = 0.0
		dir = _dir if _is_lane() or dir.length() < 0.001 else dir.normalized()
		var point: Vector3 = pos + Vector3.UP * 0.45 - dir * 0.4
		hitstop.add_frames(attack.hitstop_frames)
		target.take_hit(attack, dir, point)
		HitSpark.spawn(get_parent(), point, SPARK_COLOR, 1.3, dir)


func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	hitstop.add_frames(hit.hitstop_frames)
	velocity += direction * hit.knockback * stats.knockback_taken
	_flash.flash()
	if hit.staggers and stats.staggerable:
		_end_attack()
		_stagger_left = stats.stagger_frames


## Congela branco por um instante e estoura.
func _on_died() -> void:
	_end_attack()
	_death_left = DEATH_FRAMES
	_shape.set_deferred("disabled", true)


func _tick_death() -> void:
	_death_left -= 1
	if _death_left > 0:
		return
	var middle: Vector3 = global_position + Vector3.UP * stats.body_size.y * 0.5
	HitSpark.spawn(get_parent(), middle, stats.body_color, 1.6 * stats.body_size.x)
	queue_free()


func _pose(pose: Vector3) -> void:
	_body.scale = pose.maxf(0.01)


## Tamanho e cor vêm dos dados, para um tipo novo de inimigo não pedir cena nova.
func _apply_look() -> void:
	var base: Vector3 = stats.body_size
	var box: BoxShape3D = BoxShape3D.new()
	box.size = base
	_shape.shape = box
	_shape.position.y = base.y * 0.5
	var mesh_node: MeshInstance3D = _body.get_node("Mesh")
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = base
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = stats.body_color
	mat.roughness = 0.8
	mesh.material = mat
	mesh_node.mesh = mesh
	mesh_node.position.y = base.y * 0.5
	var eyes: Node3D = _body.get_node("Eyes")
	eyes.position = Vector3(0.0, base.y * 0.72, -base.z * 0.5)
	eyes.scale = Vector3.ONE * base.x
	(get_node("HealthBar") as Node3D).position.y = base.y + 0.45
	_pose(Vector3.ZERO)
