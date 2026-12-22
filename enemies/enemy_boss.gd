class_name EnemyBoss
extends EnemyCube
## Mini-chefe: sequência com final variável, postura que o põe de joelhos, castigo para quem
## se descuida e outros golpes na segunda metade da vida.

## Quadros que ainda contam como cuidar de alguém.
const AID_FRAMES: int = 20
const PUNISH_CONE: float = 0.35

@export var boss: BossData

## O Devorador só vira chefe depois de comer.
var starts_as_boss: bool = true
var posture: Posture
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _boss: bool = false
var _phase: int = 1
var _punish_wait: int = 0
var _kneel_left: int = 0
var _grips: bool = false
## Golpes que valem nas duas fases.
var _traits: Array[AttackData] = []


func _ready() -> void:
	posture = Posture.new(boss.posture, boss.posture_drain)
	super()
	if starts_as_boss:
		_grips = boss.grips
		_become_boss()


func is_boss() -> bool:
	return _boss


func is_kneeling() -> bool:
	return _kneel_left > 0


func _physics_process(delta: float) -> void:
	_punish_wait = maxi(_punish_wait - 1, 0)
	if _boss and is_alive():
		posture.tick()
		if _kneel_left > 0:
			_kneel_left -= 1
			set_pose(Vector3(1.1, 0.6, 1.1) if _kneel_left > 0 else Vector3.ONE)
		elif _phase == 1 and _damageable.health <= _damageable.max_health * boss.phase_two_at:
			_enter_phase_two()
	super(delta)


## Num mini-chefe, a sobrecarga enche a postura em vez de paralisar.
func stun(frames: int) -> void:
	if not _boss:
		super(frames)
	elif posture.add(boss.posture_stun) and not is_kneeling():
		_kneel()


## Preso pelo herói: aberto e sem agir por estes quadros.
func pin(frames: int) -> void:
	_kneel_left = frames
	super.stun(frames)


func _chase() -> Vector3:
	if _boss and _punish_wait == 0 and _punish_careless():
		return Vector3.ZERO
	return super()


func _become_boss() -> void:
	_boss = true
	_damageable.max_attackers = 3
	_make_posture_bar()
	for blow: AttackData in boss.combo:
		_sequence.append(blow.duplicate() as AttackData)
	_traits.append_array(boss.traits)
	_set_moves(boss.phase_one)


func _make_posture_bar() -> void:
	var bar: PostureBar = PostureBar.new()
	bar.posture = posture
	bar.name = "PostureBar"
	add_child(bar)
	bar.position.y = stats.body_size.y + 0.45


func _set_moves(own: Array[AttackData]) -> void:
	_attacks = [_sequence[0]]
	_attacks.append_array(own)
	_attacks.append_array(_traits)
	start_with_attack(1)


func _learn(move: AttackData, from: float) -> void:
	for known: AttackData in _traits:
		if known.lane_width == move.lane_width:
			return
	var copy: AttackData = move.duplicate() as AttackData
	copy.start_distance = from
	_traits.append(copy)
	_attacks.append(copy)


func _enter_phase_two() -> void:
	_phase = 2
	_end_attack()
	_set_moves(boss.phase_two)
	_sfx_slam.play()
	GasFx.ring(get_parent(), global_position, 4.0, SPARK_COLOR)
	var camera: IsoCamera = get_viewport().get_camera_3d() as IsoCamera
	if camera:
		camera.add_trauma(0.6)


## O final da sequência muda a cada vez: rápido ou atrasado.
func _end_attack() -> void:
	super()
	if _boss:
		_sequence[-1].startup_frames = boss.endings[rng.randi() % boss.endings.size()]


func _start_attack(dir: Vector3) -> void:
	super(dir)
	if attack.start_distance > 0.0 and not _is_lane() and not attack.tracks_target:
		_center = _target.body().global_position
		_warning.follow(_center)
		_throw_spit()


## Bola que cai no centro da marca junto com o dano.
func _throw_spit() -> void:
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.3
	ball.height = 0.6
	ball.material = GasFx.material(SPARK_COLOR)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = ball
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(node)
	var from: Vector3 = global_position + Vector3.UP * stats.body_size.y
	var to: Vector3 = _center
	var fly: Callable = func(t: float) -> void:
		node.global_position = from.lerp(to, t) + Vector3.UP * 3.0 * sin(PI * t)
	fly.call(0.0)
	var seconds: float = float(attack.startup_frames) / Engine.physics_ticks_per_second
	var tween: Tween = node.create_tween()
	tween.tween_method(fly, 0.0, 1.0, seconds)
	tween.tween_callback(node.queue_free)


## Bote em quem recarrega, cura ou levanta alguém na frente dele.
func _punish_careless() -> bool:
	var now: int = Engine.get_physics_frames()
	var front: Vector3 = -_body.global_basis.z.normalized()
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var agent: AgentCube = node.get_parent() as AgentCube
		if agent == null or agent.is_down():
			continue
		var helping: bool = now - agent.last_aid_frame < AID_FRAMES
		if not helping and not agent.shot.magazine.is_reloading():
			continue
		var to: Vector3 = agent.global_position - global_position
		to.y = 0.0
		var dist: float = maxf(to.length(), 0.001)
		var dir: Vector3 = to / dist
		if dist > boss.punish_reach or dir.dot(front) < PUNISH_CONE:
			continue
		if _wall_distance(dir, dist) < dist:
			continue
		_punish_wait = boss.punish_wait
		_target = agent.damageable
		attack = boss.punish
		_start_attack(dir)
		return true
	return false


func _on_struck(target: Damageable) -> void:
	var agent: AgentCube = target.body() as AgentCube
	if _grips and agent:
		agent.bind.slow(boss.grip_frames)


func _on_damaged(hit: AttackData, direction: Vector3, point: Vector3) -> void:
	super(hit, direction, point)
	if not _boss or is_kneeling():
		return
	var behind: bool = direction.dot(-_body.global_basis.z.normalized()) > 0.5
	var amount: float = boss.posture_heavy if hit.staggers else 0.0
	if posture.add(amount + (boss.posture_back if behind else 0.0)):
		_kneel()


## Aberto por uns segundos: a hora de gastar tudo nele.
func _kneel() -> void:
	_kneel_left = boss.kneel_frames
	super.stun(boss.kneel_frames)
	GasFx.ring(get_parent(), global_position, 2.5, Color.WHITE)
