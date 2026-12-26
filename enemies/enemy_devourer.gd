class_name EnemyDevourer
extends EnemyBoss
## Devorador: larga a equipe para comer mutantes feridos. Cada refeição cura, aumenta o corpo
## e copia um traço da presa. Com três, vira mini-chefe.

const TEETH_COLOR: Color = Color(0.93, 0.9, 0.8)
const BITE_GAP: float = 0.7
## Empurrada para longe disto, a presa escapa.
const MEAL_REACH: float = 4.0

@export var data: DevourerData

var _meals: int = 0
var _prey: EnemyCube
## Quadros que faltam da refeição; -1 = não está comendo.
var _meal_left: int = -1
var _rest: int = 0
var _teeth: Array[MeshInstance3D] = []


func _ready() -> void:
	stats = stats.duplicate() as EnemyStats
	boss = data
	starts_as_boss = false
	super()
	_add_teeth()


func meals() -> int:
	return _meals


## Entra já crescido: come na hora até três do grupo, sem luta.
func feast(group: Array[EnemyCube]) -> void:
	for enemy: EnemyCube in group:
		if enemy != self and _meals < data.meals_to_boss:
			_begin_meal(enemy)
			_swallow()


func is_eating() -> bool:
	return _meal_left >= 0


## O caído mais perto; sem caído, o ferido mais perto.
func _find_prey() -> EnemyCube:
	var best: EnemyCube = null
	var best_dist: float = data.smell
	var best_fallen: bool = false
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or enemy == self or enemy is EnemyDevourer:
			continue
		var fallen: bool = enemy.life.is_fallen() and not enemy.fall.held
		if not fallen and not (life.is_alive() and _is_weak(enemy)):
			continue
		var dist: float = global_position.distance_to(enemy.global_position)
		if dist > data.smell or (best_fallen and not fallen):
			continue
		if dist < best_dist or (fallen and not best_fallen):
			best = enemy
			best_dist = dist
			best_fallen = fallen
	return best


func _is_weak(enemy: EnemyCube) -> bool:
	var life_left: float = enemy.life.health / enemy.life.max_health
	return life_left <= data.hungry_below and not enemy.mutation.is_roaring()


func _begin_meal(prey: EnemyCube) -> void:
	_prey = prey
	_meal_left = data.meal_frames
	prey.stun(data.meal_frames + 10)
	prey.fall.paused = true
	Sfx.dress(_sfx_warn, &"tear", -8.0)
	_sfx_warn.play()


## Mastiga até o fim. Se alguém finalizar a presa antes, ele fica sem nada.
func _chew() -> void:
	var lost: bool = not is_instance_valid(_prey)
	lost = lost or not (_prey.is_alive() or _prey.life.is_fallen())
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
	if is_instance_valid(_prey):
		_prey.fall.paused = false
		_prey.stun(1)
	_prey = null
	_meal_left = -1
	_rest = data.rest_frames
	set_pose(Vector3.ONE)


func _swallow() -> void:
	var eaten: EnemyStats = _prey.stats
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
	prey.life.finish()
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


func _let_go() -> void:
	_drop_prey()
	super()


func _add_teeth() -> void:
	for old: MeshInstance3D in _teeth:
		old.queue_free()
	_teeth.clear()
	if stats.model:
		return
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


func _physics_process(delta: float) -> void:
	_rest = maxi(_rest - 1, 0)
	super(delta)


func stun(frames: int) -> void:
	if not _boss:
		_drop_prey()
	super(frames)


func _chase() -> Vector3:
	if is_eating():
		_chew()
		return Vector3.ZERO
	if _boss:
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


## Fim do rugido: agora é mini-chefe.
func _on_mutated() -> void:
	stats.staggerable = false
	stats.knockback_taken = 0.1
	stats.move_speed = maxf(stats.move_speed, data.boss_speed)
	stats.money += data.boss_money
	stats.down_frames = data.boss_down_frames
	stats.rise_health = data.boss_rise_health
	stats.body_size *= data.growth
	_damageable.revive(data.boss_health)
	_refresh_body()
	_become_boss()


func _on_damaged(hit: AttackData, direction: Vector3, point: Vector3) -> void:
	if hit.staggers:
		_drop_prey()
	super(hit, direction, point)
