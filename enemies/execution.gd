class_name Execution
extends RefCounted
## Um mutante vai até um agente caído e o finaliza. Um só por vez na luta inteira.

const DATA: ExecutionData = preload("res://data/execution.tres")
const LOOK_EVERY: int = 10

## Para onde o mutante deve ficar virado.
var look: Vector3 = Vector3.FORWARD

var _victim: AgentCube
var _frame: int = 0
var _walked: int = 0
var _ready_at: int = 0
var _steer: WallSteer = WallSteer.new()


## Caído há tempo bastante e ainda com chance de ser levantado.
static func open_to(agent: AgentCube) -> bool:
	var clock: DownClock = agent.down_clock
	return clock != null and clock.down and clock.age >= DATA.grace_frames


## Já tem alguém finalizando nesta luta.
static func is_happening(tree: SceneTree) -> bool:
	for node: Node in tree.get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy and enemy.execution.victim() != null:
			return true
	return false


## Quem está finalizando um destes agentes agora; nulo se ninguém.
static func killer_of(agents: Array[AgentCube]) -> EnemyCube:
	for agent: AgentCube in agents:
		if agent.is_down() and is_instance_valid(agent.executioner):
			return agent.executioner
	return null


func victim() -> AgentCube:
	return _victim if is_instance_valid(_victim) else null


## Em cima do corpo, já golpeando.
func is_striking() -> bool:
	return victim() != null and _frame > 0


func progress() -> float:
	return float(_frame) / DATA.frames


func can_go(enemy: EnemyCube) -> bool:
	if not enemy.stats.executes or enemy.asleep or not enemy.is_alive():
		return false
	return not enemy.is_staggered() and SimClock.now() >= _ready_at


## Se este mutante deve largar a luta agora para finalizar alguém.
func wants(enemy: EnemyCube) -> bool:
	if _victim != null:
		if victim() != null and _victim.down_clock.down:
			return true
		_forget()
		return false
	if not can_go(enemy) or SimClock.now() % LOOK_EVERY != 0:
		return false
	var target: AgentCube = _nearest_open(enemy)
	if target == null or is_happening(enemy.get_tree()) or not _is_closest(enemy, target):
		return false
	_victim = target
	_victim.executioner = enemy
	_frame = 0
	_walked = 0
	return true


## Velocidade até o corpo; chegando, conta e finaliza.
func step(enemy: EnemyCube) -> Vector3:
	var to: Vector3 = _victim.global_position - enemy.global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist > 0.05:
		look = to / dist
	if _frame == 0 and dist > DATA.reach + enemy.stats.body_size.x * 0.5:
		_walked += 1
		if _walked > DATA.walk_frames:
			cancel()
			return Vector3.ZERO
		look = _steer.steer(enemy, look, dist, enemy.stats.body_size.x * 0.5)
		return look * enemy.stats.move_speed
	_frame += 1
	if _frame >= DATA.frames:
		var done: AgentCube = _victim
		_forget()
		if done.is_down():
			done.finished_off.emit()
	return Vector3.ZERO


## Interrompido: só tenta de novo depois da espera.
func cancel() -> void:
	if _victim == null:
		return
	_ready_at = SimClock.now() + DATA.rest_frames
	_forget()


func _forget() -> void:
	if is_instance_valid(_victim):
		_victim.executioner = null
	_victim = null
	_frame = 0


func _nearest_open(enemy: EnemyCube) -> AgentCube:
	var best: AgentCube = null
	var best_dist: float = DATA.range
	for node: Node in enemy.get_tree().get_nodes_in_group(Damageable.GROUP):
		var agent: AgentCube = node.get_parent() as AgentCube
		if agent == null or not open_to(agent):
			continue
		var dist: float = enemy.global_position.distance_to(agent.global_position)
		if dist <= best_dist:
			best = agent
			best_dist = dist
	return best


func _is_closest(enemy: EnemyCube, target: AgentCube) -> bool:
	var mine: float = enemy.global_position.distance_to(target.global_position)
	for node: Node in enemy.get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: EnemyCube = node.get_parent() as EnemyCube
		if other == null or other == enemy or not other.execution.can_go(other):
			continue
		if other.global_position.distance_to(target.global_position) < mine:
			return false
	return true
