class_name EnemyCube
extends CharacterBody3D
## Inimigo do protótipo: persegue o agente mais perto e ataca uma área marcada no chão,
## em círculo (pancada) ou em faixa (investida), parada desde o aviso; ou marca um alvo só,
## que a mira segue até o bote. O dano só cai quando o aviso termina.

const SPARK_COLOR: Color = Color(1.0, 0.2, 0.12, 1.0)
## Meio corpo de um agente: a investida acerta no contato, antes de empurrar.
const AGENT_HALF: float = 0.5
const WALLS_ONLY: int = 1
## A mira solta o alvo a esta distância, em vezes a distância de início do golpe.
const LEASH: float = 2.5
## Onde o bote para, a partir do centro da marca.
const POUNCE_GAP: float = 1.0
## Quadros antes do golpe comum em que o corpo pisca: a hora de esquivar.
const TELL_FRAMES: int = 10
## Quadros em que a área do golpe comum aparece depois do impacto.
const IMPACT_FRAMES: int = 6
## Distância em que ronda o alvo enquanto espera vaga para atacar.
const CIRCLE_DISTANCE: float = 3.2
const DEATH_FRAMES: int = 7
const SPAWN_FRAMES: int = 35

@export var stats: EnemyStats
## Preparação = duração do aviso; alcance = raio do círculo ou comprimento da faixa.
@export var attack: AttackData
## Outros golpes, usados em rodízio com o primeiro.
@export var other_attacks: Array[AttackData] = []

var hitstop: HitstopClock = HitstopClock.new()

var _guard: WallGuard = WallGuard.new()
var _attacks: Array[AttackData] = []
var _attack_index: int = 0
var _target: Damageable
var _pounce: Vector3 = Vector3.ZERO
var _frame: int = -1
var _center: Vector3 = Vector3.ZERO
var _dir: Vector3 = Vector3.FORWARD
var _length: float = 0.0
var _already_hit: Array[Damageable] = []
var _death_left: int = 0
var _stagger_left: int = 0
var _spawn_left: int = SPAWN_FRAMES
var _detour_side: float = 0.0
var _circle_side: float = 1.0
var _eyes_scale: float = 1.0
var _body_material: StandardMaterial3D = StandardMaterial3D.new()
var _eyes_material: StandardMaterial3D = StandardMaterial3D.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _sfx_warn: AudioStreamPlayer = AudioStreamPlayer.new()
var _sfx_slam: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _body: Node3D = $Body
@onready var _eyes: MeshInstance3D = $Body/Eyes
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
	_attacks.append(attack)
	_attacks.append_array(other_attacks)
	_damageable.revive(stats.max_health)
	_damageable.extra_radius = maxf(stats.body_size.x * 0.5 - 0.5, 0.0)
	_damageable.damaged.connect(_on_damaged)
	_damageable.died.connect(_on_died)
	_apply_look()
	_sfx_warn.stream = SfxSynth.make_warning()
	_sfx_warn.volume_db = -14.0
	add_child(_sfx_warn)
	_sfx_slam.stream = SfxSynth.make_hit()
	_sfx_slam.volume_db = -8.0
	_sfx_slam.pitch_scale = 1.0 / stats.body_size.x
	add_child(_sfx_slam)


## Escolhe com qual golpe do rodízio começar (para a onda não atacar toda igual).
func start_with_attack(index: int) -> void:
	_circle_side = 1.0 if index % 2 == 0 else -1.0
	_attack_index = index % _attacks.size()
	attack = _attacks[_attack_index]


## Centro da área que vai (ou acabou de) dar dano.
func strike_center() -> Vector3:
	return _center


func is_attacking() -> bool:
	return _frame >= 0


## Quadros até o golpe em curso acertar este alvo onde ele está; -1 se não vai acertar.
func frames_to_hit(target: Damageable) -> int:
	if not is_attacking() or _frame >= attack.startup_frames + attack.active_frames:
		return -1
	var left: int = maxi(attack.startup_frames - _frame, 0)
	if attack.tracks_target:
		return left if target == _target else -1
	var pos: Vector3 = target.body().global_position
	var inside: bool = false
	if _is_lane():
		inside = AttackMath.in_lane(_center, _dir, pos, _length + 0.5, attack.lane_width + 1.0)
	else:
		inside = AttackMath.in_arc(_center, Vector3.FORWARD, pos, attack.reach + 0.4, 360.0)
	return left if inside else -1


## Direção mais curta para sair da área do golpe em curso.
func way_out(pos: Vector3) -> Vector3:
	var to: Vector3 = pos - (global_position if attack.tracks_target else _center)
	to.y = 0.0
	if _is_lane() or attack.tracks_target:
		var side: Vector3 = _dir.cross(Vector3.UP)
		return side if to.dot(side) >= 0.0 else -side
	return to.normalized() if to.length() > 0.05 else _dir


func is_staggered() -> bool:
	return _stagger_left > 0


func _physics_process(delta: float) -> void:
	if not _damageable.is_alive():
		_tick_death()
		return
	_guard.keep_out(self)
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
	if _is_pouncing():
		velocity = _pounce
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
	if to.length() <= _start_distance() and not blocked:
		if not attack.ground_mark and not target.claim_attack(self):
			return _circle(dir, to.length())
		_target = target
		_start_attack(dir)
		return Vector3.ZERO
	dir = _around_wall(dir, blocked)
	_body.rotation.y = atan2(-dir.x, -dir.z)
	return dir * stats.move_speed


## Ronda de lado, sem parar, até abrir vaga para atacar.
func _circle(dir: Vector3, dist: float) -> Vector3:
	_body.rotation.y = atan2(-dir.x, -dir.z)
	if is_on_wall():
		_circle_side = -_circle_side
	var side: Vector3 = dir.cross(Vector3.UP) * _circle_side
	var pull: float = clampf(dist - CIRCLE_DISTANCE, -1.0, 1.0)
	return (side + dir * pull).normalized() * stats.move_speed * 0.6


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


func _start_distance() -> float:
	return attack.start_distance if attack.start_distance > 0.0 else stats.attack_distance


## No bote: os últimos quadros do aviso, com a marca já travada.
func _is_pouncing() -> bool:
	if not attack.tracks_target or not is_attacking():
		return false
	return _frame > attack.startup_frames - attack.lock_frames and _frame <= attack.startup_frames


## Mantém a marca no alvo. Parede no meio ou distância demais soltam a mira.
func _track() -> void:
	var lock_at: int = attack.startup_frames - attack.lock_frames
	if _frame > lock_at:
		return
	if not is_instance_valid(_target) or not _target.is_alive():
		_end_attack()
		return
	var spot: Vector3 = _target.body().global_position
	var to: Vector3 = spot - global_position
	to.y = 0.0
	var dist: float = to.length()
	var dir: Vector3 = to / dist if dist > 0.001 else _dir
	if dist > _start_distance() * LEASH or _wall_distance(dir, dist) < dist:
		_end_attack()
		return
	_center = spot
	_dir = dir
	_body.rotation.y = atan2(-dir.x, -dir.z)
	_warning.follow(spot)
	if _frame == lock_at:
		var ticks: int = Engine.physics_ticks_per_second
		_pounce = dir * maxf(dist - POUNCE_GAP, 0.0) / attack.lock_frames * ticks
		collision_mask = WALLS_ONLY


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
	elif attack.tracks_target:
		_center = _target.body().global_position
		_warning.show_target(_center, attack.reach)
	else:
		_center = global_position + dir * stats.area_offset
		_warning.show_at(_center, attack.reach)
	_warning.visible = attack.ground_mark
	_sfx_warn.pitch_scale = _warning_pitch()
	_sfx_warn.play()


## Cada tipo de golpe tem um tom próprio, para reconhecer de ouvido.
func _warning_pitch() -> float:
	if attack.tracks_target:
		return 1.9
	return 1.4 if _is_lane() else 1.0 / stats.body_size.x


func _step_attack() -> void:
	match AttackTimeline.phase_at(attack, _frame):
		AttackTimeline.Phase.STARTUP:
			var t: float = float(_frame) / attack.startup_frames
			if attack.tracks_target:
				_track()
				if not is_attacking():
					return
			_warning.set_progress(t)
			_update_tell(t)
			# Pose de aviso: a pancada se ergue; a investida se abaixa e recua.
			if attack.tracks_target:
				_pose(Vector3(1.0 - 0.3 * t, 1.0 - 0.15 * t, 1.0 + 0.35 * t))
			elif _is_lane():
				_pose(Vector3(1.0 + 0.2 * t, 1.0 - 0.4 * t, 1.0 + 0.2 * t))
			else:
				_pose(Vector3(1.0 - 0.2 * t, 1.0 + 0.45 * t, 1.0 - 0.2 * t))
		AttackTimeline.Phase.ACTIVE:
			if _frame == attack.startup_frames:
				_warning.set_progress(1.0)
				_warning.visible = true
				_update_tell(0.0)
				collision_mask = WALLS_ONLY if _is_lane() else collision_mask
				_pose(Vector3(0.75, 0.9, 1.5) if _is_lane() else Vector3(1.3, 0.55, 1.3))
				_sfx_slam.play()
			_check_hits()
		AttackTimeline.Phase.RECOVERY:
			if _frame == attack.startup_frames + attack.active_frames:
				_stop_strike()
				_warning.visible = not attack.ground_mark
			elif _frame == attack.startup_frames + attack.active_frames + IMPACT_FRAMES:
				_warning.visible = false
			_body.scale = _body.scale.lerp(Vector3.ONE, 0.12)
		AttackTimeline.Phase.IDLE:
			_end_attack()
			return
	_frame += 1


## Corpo avermelha e olhos crescem na preparação; tudo pisca branco pouco antes do golpe.
## O corpo inteiro muda porque os olhos somem quando o inimigo está de costas.
func _update_tell(t: float) -> void:
	_eyes.scale = Vector3.ONE * _eyes_scale * (1.0 + 0.9 * t)
	var left: int = attack.startup_frames - _frame
	var blink: bool = t > 0.0 and left <= TELL_FRAMES and left % 4 < 2
	_eyes_material.albedo_color = Color.WHITE if blink else Color(0.9, 0.1, 0.08)
	var warm: Color = stats.body_color.lerp(Color(0.95, 0.15, 0.1), 0.6 * t)
	_body_material.albedo_color = Color.WHITE if blink else warm
	_body_material.emission_enabled = blink


func _stop_strike() -> void:
	_warning.visible = false
	collision_mask = 7
	if _is_lane() or attack.tracks_target:
		velocity = Vector3.ZERO


func _end_attack() -> void:
	_stop_strike()
	if is_attacking():
		start_with_attack(_attack_index + 1)
	_frame = -1
	if is_instance_valid(_target):
		_target.release_attack(self)
	_target = null
	_update_tell(0.0)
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
		if attack.tracks_target and target != _target:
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
	_body_material.albedo_color = stats.body_color
	_body_material.roughness = 0.8
	_body_material.emission = Color.WHITE
	mesh.material = _body_material
	mesh_node.mesh = mesh
	mesh_node.position.y = base.y * 0.5
	_eyes_scale = base.x
	_eyes_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_eyes_material.albedo_color = Color(0.9, 0.1, 0.08)
	_eyes.material_override = _eyes_material
	_eyes.position = Vector3(0.0, base.y * 0.72, -base.z * 0.5)
	_eyes.scale = Vector3.ONE * base.x
	(get_node("HealthBar") as Node3D).position.y = base.y + 0.45
	_pose(Vector3.ZERO)
