class_name EnemyDevourer
extends EnemyCube
## Devorador: larga a equipe para comer mutantes feridos. Cada refeição cura, aumenta o corpo
## e copia um traço da presa. Com três, vira mini-chefe.

const TEETH_COLOR: Color = Color(0.93, 0.9, 0.8)
const BITE_GAP: float = 0.7
## Empurrada para longe disto, a presa escapa.
const MEAL_REACH: float = 4.0
const FINISH: float = 99999.0
## Quadros que ainda contam como cuidar de alguém.
const AID_FRAMES: int = 20
const PUNISH_CONE: float = 0.35

@export var data: DevourerData

var posture: Posture
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _meals: int = 0
var _prey: EnemyCube
## Quadros que faltam da refeição; -1 = não está comendo.
var _meal_left: int = -1
var _rest: int = 0
var _boss: bool = false
var _phase: int = 1
var _punish_wait: int = 0
var _kneel_left: int = 0
var _grips: bool = false
## Golpes que vieram das presas, usados também como mini-chefe.
var _traits: Array[AttackData] = []
var _teeth: Array[MeshInstance3D] = []


func _ready() -> void:
	stats = stats.duplicate() as EnemyStats
	posture = Posture.new(data.posture, data.posture_drain)
	super()
	_add_teeth()


func meals() -> int:
	return _meals


func is_boss() -> bool:
	return _boss


## Entra já crescido: come na hora até três do grupo, sem luta.
func feast(group: Array[EnemyCube]) -> void:
	for enemy: EnemyCube in group:
		if enemy != self and _meals < data.meals_to_boss:
			_begin_meal(enemy)
			_swallow()


func is_eating() -> bool:
	return _meal_left >= 0


func is_kneeling() -> bool:
	return _kneel_left > 0


func _physics_process(delta: float) -> void:
	_rest = maxi(_rest - 1, 0)
	_punish_wait = maxi(_punish_wait - 1, 0)
	if _boss and is_alive():
		posture.tick()
		if _kneel_left > 0:
			_kneel_left -= 1
			set_pose(Vector3(1.1, 0.6, 1.1) if _kneel_left > 0 else Vector3.ONE)
		elif _phase == 1 and _damageable.health <= _damageable.max_health * data.phase_two_at:
			_enter_phase_two()
	super(delta)


## Como mini-chefe, a sobrecarga enche a postura em vez de paralisar.
func stun(frames: int) -> void:
	if not _boss:
		_drop_prey()
		super(frames)
	elif posture.add(data.posture_stun) and not is_kneeling():
		_kneel()


func _chase() -> Vector3:
	if is_eating():
		_chew()
		return Vector3.ZERO
	if _boss:
		if _punish_wait == 0 and _punish_careless():
			return Vector3.ZERO
		return super()
	var prey: EnemyCube = _find_prey() if _rest == 0 else null
	if prey == null:
		return super()
	var to: Vector3 = prey.global_position - global_position
	to.y = 0.0
	var dist: float = maxf(to.length(), 0.001)
	if dist <= (stats.body_size.z + prey.stats.body_size.z) * 0.5 + BITE_GAP:
		_face(to / dist)
		_begin_meal(prey)
		return Vector3.ZERO
	var dir: Vector3 = _steer.steer(self, to / dist, dist, stats.body_size.x * 0.5)
	_face(dir)
	return dir * stats.move_speed * data.hungry_speed


## Mutante ferido mais perto.
func _find_prey() -> EnemyCube:
	var best: EnemyCube = null
	var best_dist: float = data.smell
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or enemy == self or not life.is_alive() or enemy is EnemyDevourer:
			continue
		if life.health > life.max_health * data.hungry_below or enemy.mutation.is_roaring():
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist < best_dist:
			best = enemy
			best_dist = dist
	return best


func _begin_meal(prey: EnemyCube) -> void:
	_prey = prey
	_meal_left = data.meal_frames
	prey.stun(data.meal_frames + 10)
	_sfx_warn.pitch_scale = 0.6
	_sfx_warn.play()


## Mastiga até o fim. Se a equipe matar a presa antes, ele fica sem nada.
func _chew() -> void:
	var lost: bool = not is_instance_valid(_prey) or not _prey.is_alive()
	if lost or global_position.distance_to(_prey.global_position) > MEAL_REACH:
		_drop_prey()
		return
	_meal_left -= 1
	var bite: float = absf(sin(_meal_left * 0.16))
	set_pose(Vector3(1.0 + 0.12 * bite, 1.0 - 0.18 * bite, 1.0 + 0.2 * bite))
	if _meal_left % 30 == 0:
		_sfx_slam.play()
		var spot: Vector3 = _prey.global_position + Vector3.UP * 0.6
		HitSpark.spawn(get_parent(), spot, SPARK_COLOR, 0.8)
	if _meal_left <= 0:
		_swallow()


func _drop_prey() -> void:
	if not is_eating():
		return
	if is_instance_valid(_prey) and _prey.is_alive():
		_prey.stun(1)
	_prey = null
	_meal_left = -1
	_rest = data.rest_frames
	set_pose(Vector3.ONE)


func _swallow() -> void:
	var eaten: EnemyStats = _prey.stats
	var bite: AttackData = AttackData.new()
	bite.damage = FINISH
	bite.hitstop_frames = 0
	# O dinheiro da presa fica com ele.
	_prey.stats = eaten.duplicate() as EnemyStats
	_prey.stats.money = 0
	var prey: EnemyCube = _prey
	_prey = null
	_meal_left = -1
	_rest = data.rest_frames
	_meals += 1
	stats.money += roundi(eaten.money * data.money_gain)
	_copy_trait(eaten)
	_grow(eaten.max_health * data.health_gain)
	(prey.get_node("Damageable") as Damageable).take_hit(bite, Vector3.ZERO, prey.global_position)
	if _meals >= data.meals_to_boss:
		mutation.unstoppable = true
		mutate()


## A mutação de cada ficha diz o papel da presa.
func _copy_trait(eaten: EnemyStats) -> void:
	match eaten.mutation:
		EnemyStats.Mutation.FRENZY:
			stats.move_speed *= data.speed_gain
		EnemyStats.Mutation.RICOCHET:
			_learn(data.charge, stats.sight * 0.17)
		EnemyStats.Mutation.SECOND_SHOT:
			_learn(data.spit, data.spit.start_distance)
		EnemyStats.Mutation.SHELL:
			stats.guard_deg = data.guard_deg
			stats.turn_deg = data.guard_turn_deg
		EnemyStats.Mutation.ROOTS:
			_grips = true


func _learn(move: AttackData, from: float) -> void:
	for known: AttackData in _traits:
		if known.lane_width == move.lane_width:
			return
	var copy: AttackData = move.duplicate() as AttackData
	copy.start_distance = from
	_traits.append(copy)
	_attacks.append(copy)


func _grow(extra_health: float) -> void:
	stats.body_size *= data.growth
	var health: float = _damageable.health
	_damageable.revive(_damageable.max_health + extra_health)
	_damageable.health = minf(
		health + _damageable.max_health * data.heal_fraction, _damageable.max_health
	)
	_refresh_body()


func _refresh_body() -> void:
	_damageable.extra_radius = maxf(stats.body_size.x * 0.5 - 0.5, 0.0)
	_apply_look()
	_add_teeth()
	GasFx.ring(get_parent(), global_position, 2.0, SPARK_COLOR)


## Fim do rugido: agora é mini-chefe.
func _on_mutated() -> void:
	_boss = true
	stats.staggerable = false
	stats.knockback_taken = 0.1
	stats.move_speed = maxf(stats.move_speed, data.boss_speed)
	stats.money += data.boss_money
	stats.body_size *= data.growth
	_damageable.revive(data.boss_health)
	_damageable.max_attackers = 3
	_refresh_body()
	_make_bars()
	for blow: AttackData in data.combo:
		_sequence.append(blow.duplicate() as AttackData)
	_set_moves(data.phase_one)


func _make_bars() -> void:
	var life: HealthBar = get_node("HealthBar")
	(life.mesh as QuadMesh).size = Vector2(2.6, 0.22)
	life.hide_when_full = false
	var bar: PostureBar = PostureBar.new()
	bar.posture = posture
	bar.color = Color.WHITE
	bar.bar_size = Vector2(2.6, 0.12)
	bar.name = "PostureBar"
	add_child(bar)
	bar.position.y = life.position.y - 0.24


func _set_moves(own: Array[AttackData]) -> void:
	_attacks = [_sequence[0]]
	_attacks.append_array(own)
	_attacks.append_array(_traits)
	start_with_attack(1)


func _enter_phase_two() -> void:
	_phase = 2
	_end_attack()
	_set_moves(data.phase_two)
	_sfx_slam.play()
	GasFx.ring(get_parent(), global_position, 4.0, SPARK_COLOR)
	var camera: IsoCamera = get_viewport().get_camera_3d() as IsoCamera
	if camera:
		camera.add_trauma(0.6)


## O final da sequência muda a cada vez: rápido ou atrasado.
func _end_attack() -> void:
	super()
	if _boss:
		_sequence[-1].startup_frames = data.endings[rng.randi() % data.endings.size()]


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
		if dist > data.punish_reach or dir.dot(front) < PUNISH_CONE:
			continue
		if _wall_distance(dir, dist) < dist:
			continue
		_punish_wait = data.punish_wait
		_target = agent.damageable
		attack = data.punish
		_start_attack(dir)
		return true
	return false


func _on_struck(target: Damageable) -> void:
	var agent: AgentCube = target.body() as AgentCube
	if _grips and agent:
		agent.bind.slow(data.grip_frames)


func _on_damaged(hit: AttackData, direction: Vector3, point: Vector3) -> void:
	if hit.staggers:
		_drop_prey()
	super(hit, direction, point)
	if not _boss or is_kneeling():
		return
	var behind: bool = direction.dot(-_body.global_basis.z.normalized()) > 0.5
	var amount: float = data.posture_heavy if hit.staggers else 0.0
	if posture.add(amount + (data.posture_back if behind else 0.0)):
		_kneel()


## Aberto por uns segundos: a hora de gastar tudo nele.
func _kneel() -> void:
	_kneel_left = data.kneel_frames
	super.stun(data.kneel_frames)
	GasFx.ring(get_parent(), global_position, 2.5, Color.WHITE)


func _on_died() -> void:
	_drop_prey()
	super()


func _add_teeth() -> void:
	for old: MeshInstance3D in _teeth:
		old.queue_free()
	_teeth.clear()
	var base: Vector3 = stats.body_size
	for x: float in [-0.36, -0.12, 0.12, 0.36]:
		var mesh: BoxMesh = BoxMesh.new()
		mesh.size = Vector3(0.12, 0.26, 0.16) * base.x
		var mat: StandardMaterial3D = StandardMaterial3D.new()
		mat.albedo_color = TEETH_COLOR
		mesh.material = mat
		var tooth: MeshInstance3D = MeshInstance3D.new()
		tooth.mesh = mesh
		tooth.position = Vector3(base.x * x, base.y * 0.38, -base.z * 0.5)
		_body.add_child(tooth)
		_teeth.append(tooth)
