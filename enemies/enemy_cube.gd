class_name EnemyCube
extends CharacterBody3D
## Inimigo do protótipo: persegue o agente mais perto e ataca uma área marcada no chão,
## em círculo (pancada) ou em faixa (investida), parada desde o aviso; ou marca um alvo só,
## que a mira segue até o bote. O dano só cai quando o aviso termina.

## Acordou: os outros da mesma sala acordam junto.
signal woke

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
const DEATH_FRAMES: int = 7
const SPAWN_FRAMES: int = 35
## Quão atrás do tanque os frágeis se escondem.
const SHELTER_GAP: float = 2.0
const SHELTER_REACH: float = 12.0
const SEQUENCE_DASH: float = 7.0
const SEQUENCE_STEP: float = 0.9
## Dormindo, percebe a equipe a esta distância, sem parede no meio.
const WAKE_DISTANCE: float = 6.5
const BLOCK_COLOR: Color = Color(0.85, 0.88, 0.92, 1.0)

@export var stats: EnemyStats
## Preparação = duração do aviso; alcance = raio do círculo ou comprimento da faixa.
@export var attack: AttackData
## Outros golpes, usados em rodízio com o primeiro.
@export var other_attacks: Array[AttackData] = []

var hitstop: HitstopClock = HitstopClock.new()
var mutation: EnemyMutation
## Contagem para levantar, enquanto está caído.
var fall: FallClock = FallClock.new()
## Para onde o corpo tombou.
var drop: BodyDrop = BodyDrop.new()
## Finalizar agente caído.
var execution: Execution = Execution.new()
var hold: EnemyHold = EnemyHold.new()
## A placa que ele segura, se tiver.
var plate: EnemyPlate
## O que faz quando não está batendo.
var tactics: EnemyTactics = EnemyTactics.new(self)
## Parado no lugar até perceber a equipe ou apanhar.
var asleep: bool = false
## De 0 a 1 na preparação do golpe, e o pisca-pisca do fim dela.
var tell: float = 0.0
var blinking: bool = false
## Quanto o corpo some: 0 inteiro, 1 invisível.
var fade: float = 0.0
## Parado num ritual.
var casting: bool = false
## Para onde o último golpe empurrou: é para lá que ele cai.
var pushed: Vector3 = Vector3.ZERO
var life: Damageable:
	get:
		return _damageable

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
## Golpes em sequência do frenético.
var _sequence: Array[AttackData] = []
var _bounces_left: int = 0
var _slow: float = 1.0
var _slow_until: int = 0
var _squeeze: BodySqueeze = BodySqueeze.new()
var _spawn_left: int = SPAWN_FRAMES
var _steer: WallSteer = WallSteer.new()
var _eyes_scale: float = 1.0
var _yaw: float = 0.0
## O giro lento só vale depois de encarar o primeiro alvo.
var _has_faced: bool = false
var _model: EnemyModel
var _body_material: StandardMaterial3D = StandardMaterial3D.new()
var _eyes_material: StandardMaterial3D = StandardMaterial3D.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)
var _sfx_warn: AudioStreamPlayer
var _sfx_slam: AudioStreamPlayer
var _sfx_block: AudioStreamPlayer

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
		var dist: float = from.distance_to(d.body().global_position) / (d.aggro * d.veil)
		if dist <= best_dist:
			best = d
			best_dist = dist
	return best


func _ready() -> void:
	# Criados aqui: cena herdada troca o script e perderia os criados na declaração.
	mutation = EnemyMutation.new()
	_sfx_warn = AudioStreamPlayer.new()
	_sfx_slam = AudioStreamPlayer.new()
	_sfx_block = AudioStreamPlayer.new()
	_attacks.append(attack)
	_attacks.append_array(other_attacks)
	_damageable.revive(stats.max_health)
	_damageable.extra_radius = maxf(stats.body_size.x * 0.5 - 0.5, 0.0)
	_damageable.damaged.connect(_on_damaged)
	_damageable.falls = stats.down_frames > 0
	_damageable.downed.connect(_on_downed)
	_damageable.died.connect(_on_died)
	_damageable.blocked.connect(_on_blocked)
	_apply_look()
	mutation.name = "Mutation"
	mutation.finished.connect(_on_mutated)
	add_child(mutation)
	add_child(FallMarker.new().setup(self))
	Sfx.dress(_sfx_warn, &"warn_slam", -11.0)
	add_child(_sfx_warn)
	Sfx.dress(_sfx_slam, &"slam", -8.0)
	_sfx_slam.pitch_scale = 1.0 / stats.body_size.x
	add_child(_sfx_slam)
	Sfx.dress(_sfx_block, &"block", -9.0)
	add_child(_sfx_block)


## O número dele no bando: escolhe com qual golpe do rodízio começar, o lado e o ritmo.
func start_with_attack(index: int) -> void:
	tactics.enlist(index)
	_use_attack(index)


func _use_attack(index: int) -> void:
	_attack_index = index % _attacks.size()
	attack = _attacks[_attack_index]


## Centro da área que vai (ou acabou de) dar dano.
func strike_center() -> Vector3:
	return _center


func is_attacking() -> bool:
	return _frame >= 0


## Quadros até o golpe em curso acertar este alvo onde ele está; -1 se não vai acertar. Numa sala
## desligada, o golpe parou no meio e não ameaça ninguém.
func frames_to_hit(target: Damageable) -> int:
	if (
		not is_attacking()
		or not can_process()
		or _frame >= attack.startup_frames + attack.active_frames
	):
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


## Direção para se esconder do alvo atrás do tanque mais perto; zero se não há tanque ou se
## já está no lugar.
func shelter(from_target: Vector3) -> Vector3:
	var best: Vector3 = Vector3.ZERO
	var best_dist: float = SHELTER_REACH
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var tank: EnemyCube = node.get_parent() as EnemyCube
		if tank == null or tank == self or tank.stats.guard_deg <= 0.0:
			continue
		if not (node as Damageable).is_alive():
			continue
		var behind: Vector3 = tank.global_position - from_target
		behind.y = 0.0
		var to: Vector3 = tank.global_position + behind.normalized() * SHELTER_GAP - global_position
		to.y = 0.0
		if to.length() < best_dist:
			best = to
			best_dist = to.length()
	if best.length() < 0.6:
		return Vector3.ZERO
	return _steer.steer(self, best.normalized(), best.length(), stats.body_size.x * 0.5)


## O meio do tronco, de pé ou deitado: onde o tiro final entra.
func middle() -> Vector3:
	return _model.middle() if _model else global_position + Vector3.UP * stats.body_size.y * 0.3


func is_staggered() -> bool:
	return _stagger_left > 0


func is_kneeling() -> bool:
	return false


func is_eating() -> bool:
	return false


## Quadro do golpe em curso, ou -1.
func attack_frame() -> int:
	return _frame


## De 0 a 1 enquanto brota do chão.
func spawn_progress() -> float:
	return 1.0 - float(_spawn_left) / SPAWN_FRAMES


func _physics_process(delta: float) -> void:
	if SlowTime.skips():
		return
	_live(delta)


func _live(delta: float) -> void:
	if not _damageable.is_alive():
		_lie_down()
		return
	_guard.keep_out(self)
	if _spawn_left > 0:
		_spawn_left -= 1
		set_pose(Vector3.ONE * (1.0 - float(_spawn_left) / SPAWN_FRAMES))
		return
	if asleep:
		if SimClock.now() % 10 == 0 and _notices_team():
			wake()
		_wander(delta)
		return
	var roaring: bool = mutation.is_roaring()
	if fall.tick_rise() or roaring:
		_damageable.weakness = EnemyMutation.DATA.roar_weakness if roaring else 1.0
		velocity = velocity.move_toward(Vector3.ZERO, stats.acceleration * delta)
		move_and_slide()
		return
	_damageable.weakness = 1.0
	_update_guard(delta)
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
	_move(delta)


## Caído, conta até levantar; morto, conta até estourar.
func _lie_down() -> void:
	if plate:
		plate.lay(_body.global_basis.inverse() * -drop.toward, stats.lie_back)
	if not _damageable.is_fallen():
		_tick_death()
		return
	global_position = drop.step()
	if fall.tick():
		_get_up()


func _move(delta: float) -> void:
	if hitstop.tick():
		return
	var wanted: Vector3 = Vector3.ZERO
	if _stagger_left > 0:
		_stagger_left -= 1
		_body.rotation.z = sin(_stagger_left * 0.9) * 0.15
		if _stagger_left == 0:
			_body.rotation.z = 0.0
	elif tactics.is_startled():
		tactics.tick_startle()
		_face_foe()
	elif not is_attacking():
		if execution.wants(self):
			wanted = execution.step(self)
			_face(execution.look)
		else:
			wanted = _chase() * tactics.pace()
		if SimClock.now() < _slow_until:
			wanted *= _slow
	velocity = MovementMath.step_velocity(
		velocity, wanted, stats.acceleration, stats.acceleration, delta
	)
	velocity.y = MovementMath.fall(self, _gravity, delta)
	var before: Vector3 = global_position
	move_and_slide()
	WallGuard.unstick(self, velocity, before)
	_squeeze.update(self, _shape, wanted, before, is_attacking())


func is_alive() -> bool:
	return _damageable.is_alive()


## Já está no lugar quando a sala é aberta, virado para qualquer lado.
func place_asleep(yaw: float) -> void:
	asleep = true
	tactics.settle(global_position)
	_spawn_left = 0
	set_pose(Vector3.ONE)
	_body.rotation.y = yaw
	_yaw = yaw


func wake() -> void:
	if not asleep:
		return
	asleep = false
	tactics.startle()
	woke.emit()


## Passeia perto de onde nasceu enquanto não percebe ninguém.
func _wander(delta: float) -> void:
	var wanted: Vector3 = tactics.wander()
	if wanted != Vector3.ZERO:
		_face(wanted)
	elif velocity.length_squared() < 0.0001:
		return
	_update_guard(delta)
	velocity = velocity.move_toward(wanted, stats.acceleration * 0.25 * delta)
	move_and_slide()


## No susto, vira para quem o acordou.
func _face_foe() -> void:
	var target: Damageable = _foe()
	if target:
		var to: Vector3 = target.body().global_position - global_position
		_face(Vector3(to.x, 0.0, to.z).normalized())


func _notices_team() -> bool:
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	var target: Damageable = nearest_agent(global_position, nodes, WAKE_DISTANCE)
	if target == null:
		return false
	var to: Vector3 = target.body().global_position - global_position
	to.y = 0.0
	if to.length() > WAKE_DISTANCE * target.notice:
		return false
	return _wall_distance(to.normalized(), to.length()) >= to.length()


## Larga o que fazia e começa a rugir.
func mutate() -> void:
	execution.cancel()
	_end_attack()
	_stagger_left = 0
	_body.rotation.z = 0.0
	mutation.begin()


## Supressão: anda só a esta fração da velocidade por um tempo.
func slow(fraction: float, frames: int) -> void:
	_slow = fraction
	_slow_until = SimClock.now() + frames


## Sobrecarga: corta o golpe e paralisa, até o tanque.
func stun(frames: int) -> void:
	if not _damageable.is_alive():
		return
	mutation.cancel()
	execution.cancel()
	_end_attack()
	velocity = Vector3.ZERO
	_stagger_left = maxi(_stagger_left, frames)


func _face(dir: Vector3) -> void:
	_yaw = atan2(-dir.x, -dir.z)
	if stats.turn_deg <= 0.0 or not _has_faced:
		_has_faced = true
		_body.rotation.y = _yaw


## O tanque gira devagar e abre a placa ao golpear: as duas chances de feri-lo a tiro.
func _update_guard(delta: float) -> void:
	if stats.turn_deg > 0.0:
		var step: float = deg_to_rad(stats.turn_deg) * delta
		_body.rotation.y = rotate_toward(_body.rotation.y, _yaw, step)
	if plate == null:
		return
	var open: bool = is_attacking() and _frame >= attack.startup_frames
	_damageable.guard = Vector3.ZERO if open else -_body.global_basis.z.normalized()
	plate.swing(open)


## Quem atacar: o jogador parado, quem o segura ou o mais perto.
func _foe() -> Damageable:
	var chosen: AgentCube = hold.chosen(self)
	if chosen:
		return chosen.damageable
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	return nearest_agent(global_position, nodes, stats.sight)


## Golpe precisa de uma das vagas da equipe; o do chefe, não.
func _needs_slot() -> bool:
	return true


## Velocidade desejada para perseguir; começa o golpe quando chega perto.
func _chase() -> Vector3:
	var target: Damageable = _foe()
	if target == null:
		return Vector3.ZERO
	var to: Vector3 = target.body().global_position - global_position
	to.y = 0.0
	if to.length() < 0.001:
		return Vector3.ZERO
	var dir: Vector3 = to.normalized()
	var blocked: bool = _wall_distance(dir, to.length()) < to.length()
	if tactics.is_waiting() and not blocked:
		if not target.has_attack_room(self):
			return _await_turn(target, dir, to.length())
		tactics.stop_wait()
	if to.length() <= _start_distance() and not blocked:
		if _needs_slot() and not target.claim_attack(self):
			tactics.start_wait()
			return _await_turn(target, dir, to.length())
		_target = target
		_start_attack(dir)
		return Vector3.ZERO
	var way: Vector3 = to if blocked else tactics.approach(target, to)
	dir = _steer.steer(self, way.normalized(), way.length(), stats.body_size.x * 0.5)
	_face(dir)
	return dir * stats.move_speed


## A equipe já está ocupada com outros: cada tipo espera a vez do seu jeito.
func _await_turn(target: Damageable, dir: Vector3, dist: float) -> Vector3:
	_face(dir)
	return tactics.wait_turn(target, dir, dist, _start_distance())


## Distância livre até uma parede nessa direção (personagens não contam).
func _wall_distance(dir: Vector3, reach: float) -> float:
	return tactics.free_run(dir, reach)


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
	_face(dir)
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
	_face(dir)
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
	Sfx.dress(_sfx_warn, _warning_sound(), -11.0)
	_sfx_warn.play()


## Cada tipo de golpe tem o seu som, sempre igual, para reconhecer de ouvido.
func _warning_sound() -> StringName:
	if attack.tracks_target:
		return &"warn_pounce"
	return &"warn_lunge" if _is_lane() else &"warn_slam"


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
				set_pose(Vector3(1.0 - 0.3 * t, 1.0 - 0.15 * t, 1.0 + 0.35 * t))
			elif _is_lane():
				set_pose(Vector3(1.0 + 0.2 * t, 1.0 - 0.4 * t, 1.0 + 0.2 * t))
			else:
				set_pose(Vector3(1.0 - 0.2 * t, 1.0 + 0.45 * t, 1.0 - 0.2 * t))
		AttackTimeline.Phase.ACTIVE:
			if _frame == attack.startup_frames:
				_warning.set_progress(1.0)
				_warning.visible = true
				_update_tell(0.0)
				collision_mask = WALLS_ONLY if _is_lane() else collision_mask
				set_pose(Vector3(0.75, 0.9, 1.5) if _is_lane() else Vector3(1.3, 0.55, 1.3))
				_sfx_slam.play()
			_check_hits()
		AttackTimeline.Phase.RECOVERY:
			if _frame == attack.startup_frames + attack.active_frames:
				_stop_strike()
				_warning.visible = not attack.ground_mark
				if _bounce():
					return
			elif _frame == attack.startup_frames + attack.active_frames + IMPACT_FRAMES:
				_warning.visible = false
			_body.scale = _body.scale.lerp(Vector3.ONE, 0.12)
		AttackTimeline.Phase.IDLE:
			if not _next_in_sequence():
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
	tell = t
	blinking = blink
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
		tactics.side = -tactics.side
		_use_attack(_attack_index + 1)
	_frame = -1
	_bounces_left = EnemyMutation.DATA.ricochets
	if is_instance_valid(_target):
		_target.release_attack(self)
	_target = null
	_update_tell(0.0)
	set_pose(Vector3.ONE)


## Mudou de vez: fica mais forte até morrer, com espinhos roxos.
func _on_mutated() -> void:
	var data: MutationData = EnemyMutation.DATA
	stats = stats.duplicate() as EnemyStats
	stats.body_color = stats.body_color.lerp(Color(GasFx.COLOR, 1.0), 0.5)
	_add_spikes()
	_update_tell(0.0)
	set_pose(Vector3.ONE)
	match stats.mutation:
		EnemyStats.Mutation.FRENZY:
			stats.move_speed *= data.frenzy_speed
			_make_sequence()
		EnemyStats.Mutation.SHELL:
			stats.guard_deg = data.shell_deg
			_damageable.guard_deg = data.shell_deg
			_add_side_plates()


## Três pancadas: a segunda vem rápida e a última atrasa, para pegar a esquiva no susto.
func _make_sequence() -> void:
	for step: Vector2i in [Vector2i(30, 6), Vector2i(18, 6), Vector2i(34, 40)]:
		var blow: AttackData = _attacks[0].duplicate() as AttackData
		blow.startup_frames = step.x
		blow.recovery_frames = step.y
		_sequence.append(blow)
	_attacks = [_sequence[0]]
	_use_attack(0)


func _next_in_sequence() -> bool:
	var at: int = _sequence.find(attack)
	if at < 0 or at == _sequence.size() - 1:
		return false
	if not is_instance_valid(_target) or not _target.is_alive():
		return false
	var dir: Vector3 = _target.body().global_position - global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else _dir
	attack = _sequence[at + 1]
	_start_attack(dir)
	# Acompanha quem recuou.
	velocity = dir * SEQUENCE_DASH
	_center += dir * SEQUENCE_STEP
	_warning.follow(_center)
	return true


## A investida que bateu na parede vira para o agente mais perto e sai de novo.
func _bounce() -> bool:
	if stats.mutation != EnemyStats.Mutation.RICOCHET or not mutation.is_mutated():
		return false
	if _bounces_left <= 0 or _length >= attack.reach - 0.05:
		return false
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	var next: Damageable = nearest_agent(global_position, nodes, stats.sight)
	if next == null:
		return false
	_bounces_left -= 1
	var dir: Vector3 = next.body().global_position - global_position
	dir.y = 0.0
	attack = attack.duplicate() as AttackData
	attack.startup_frames = EnemyMutation.DATA.ricochet_startup
	_start_attack(dir.normalized() if dir.length() > 0.001 else -_dir)
	return true


func _add_spikes() -> void:
	var base: Vector3 = stats.body_size
	for x: float in [-0.3, 0.0, 0.3]:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.14, 0.5 if x == 0.0 else 0.34, 0.14)
		mesh.material = GasFx.material(Color(GasFx.COLOR, 1.0))
		_add_part(mesh, Vector3(base.x * x, base.y + 0.12, base.z * 0.2))


func _add_side_plates() -> void:
	var base: Vector3 = stats.body_size
	for side: float in [-1.0, 1.0]:
		var flank: EnemyPlate = EnemyPlate.cut(base.z * 1.1)
		flank.position = Vector3(side * base.x * 0.66, base.y * 0.36, 0.0)
		flank.rotation.y = -side * PI * 0.5
		_body.add_child(flank)


func _add_part(mesh: Mesh, at: Vector3) -> void:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	_body.add_child(node)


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
		if target == null or target == _damageable or not target.can_be_hit():
			continue
		if target.team == Damageable.Team.ENEMY and not attack.hurts_mutants:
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
		target.take_hit(attack, dir, point, 1.0, self)
		_on_struck(target)
		HitSpark.spawn(get_parent(), point, SPARK_COLOR, 1.3, dir)


## Depois de acertar alguém; cada tipo pode somar um efeito.
func _on_struck(_target_hit: Damageable) -> void:
	pass


func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	wake()
	var by: AgentCube = _damageable.last_attacker as AgentCube
	velocity += direction * hit.knockback * stats.knockback_taken
	pushed = Vector3(direction.x, 0.0, direction.z).normalized()
	# O clarão e a pausa são do golpe de quem joga; o do aliado não disputa a tela.
	if by == null or by.driven:
		hitstop.add_frames(hit.hitstop_frames)
		_flash.flash()
	if by and by.driven:
		hold.loosen()
	if hit.staggers or (by and by.driven):
		execution.cancel()
	if hit.staggers and mutation.is_roaring():
		mutation.cancel()
		set_pose(Vector3.ONE)
	if hit.staggers and stats.staggerable:
		_end_attack()
		_stagger_left = stats.stagger_frames


func _on_blocked(direction: Vector3, point: Vector3) -> void:
	HitSpark.spawn(get_parent(), point, BLOCK_COLOR, 0.7, -direction)
	_sfx_block.play()


## Larga tudo o que fazia: vale na queda e na morte.
func _let_go() -> void:
	mutation.unstoppable = false
	mutation.cancel()
	execution.cancel()
	_end_attack()
	_stagger_left = 0
	_body.rotation.z = 0.0
	velocity = Vector3.ZERO
	_shape.set_deferred("disabled", true)


func _on_downed() -> void:
	_let_go()
	fall.start(stats.down_frames, stats.rise_health)
	# Golpe sem direção (gás): cai de costas.
	var way: Vector3 = pushed if pushed != Vector3.ZERO else _body.global_basis.z.normalized()
	drop.start(self, way, stats.lie_back, stats.body_size.x * 0.4)


## A contagem acabou: volta à luta.
func _get_up() -> void:
	asleep = false
	fall.begin_rise()
	_shape.set_deferred("disabled", false)
	_damageable.rise(fall.health)


## Congela branco por um instante e estoura.
func _on_died() -> void:
	_let_go()
	fall.stop()
	_death_left = DEATH_FRAMES


func _tick_death() -> void:
	_death_left -= 1
	if _death_left > 0:
		return
	var middle: Vector3 = global_position + Vector3.UP * stats.body_size.y * 0.5
	HitSpark.spawn(get_parent(), middle, stats.body_color, stats.body_size.x)
	queue_free()


func set_pose(pose: Vector3) -> void:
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
	if stats.guard_deg > 0.0:
		_make_plate(base)
	_wear_model()
	set_pose(Vector3.ZERO)


## Com modelo, o cubo some e só serve de medida.
func _wear_model() -> void:
	if stats.model == null:
		return
	for part: Node in _body.get_children():
		if part is MeshInstance3D and part != plate:
			(part as MeshInstance3D).visible = false
	if _model == null:
		_model = EnemyModel.new().setup(self)
		add_child(_model)


func _make_plate(base: Vector3) -> void:
	if plate:
		plate.queue_free()
	plate = EnemyPlate.cut(base.x * 1.2)
	plate.fit(base)
	_body.add_child(plate)
	_damageable.guard_deg = stats.guard_deg
