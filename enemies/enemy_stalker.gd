class_name EnemyStalker
extends EnemyCube
## Espreitador: quase invisível, ronda a equipe e pula no agente mais isolado. O 3 perto dele
## o revela, o 2 o enxerga de longe, e qualquer dano o mostra por um tempo.

const FADED: float = 0.86
const GLIMPSED: float = 0.5
const SCOUT: int = 2
const RADIO: int = 3
const SCOUT_RANGE: float = 14.0
const RADIO_RANGE: float = 7.0
const REVEAL_FRAMES: int = 180
## Longe assim do colega mais perto, o agente vira presa.
const ALONE: float = 4.5
## Cansou de esperar alguém se separar.
const PATIENCE: int = 540
const FADE_STEP: float = 0.06
## Quadros fugindo depois do bote.
const FLEE_FRAMES: int = 80

var _shown_left: int = 0
var _waited: int = 0
var _rest: int = 0


## Quem está mais longe do resto da equipe, e quanto.
static func most_alone(agents: Array[Damageable]) -> Dictionary:
	var best: Damageable = null
	var best_gap: float = -1.0
	for one: Damageable in agents:
		var gap: float = INF
		for other: Damageable in agents:
			if other != one:
				var far: float = one.body().global_position.distance_to(
					other.body().global_position
				)
				gap = minf(gap, far)
		if gap > best_gap:
			best = one
			best_gap = gap
	return {"target": best, "gap": best_gap}


func _physics_process(delta: float) -> void:
	_shown_left = maxi(_shown_left - 1, 0)
	_rest = maxi(_rest - 1, 0)
	if is_alive():
		_hide()
	super(delta)


func _hide() -> void:
	var seen: float = FADED
	for agent: Damageable in _team():
		var body: AgentCube = agent.body() as AgentCube
		if body == null:
			continue
		var far: float = global_position.distance_to(body.global_position)
		if body.number() == RADIO and far < RADIO_RANGE:
			_shown_left = maxi(_shown_left, 30)
		elif body.number() == SCOUT and far < SCOUT_RANGE:
			seen = GLIMPSED
	if _shown_left > 0 or is_attacking() or is_staggered() or execution.victim():
		seen = 0.0
	_damageable.hidden = seen == FADED
	fade = move_toward(fade, seen, FADE_STEP)


func _team() -> Array[Damageable]:
	var team: Array[Damageable] = []
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		if life and life.team == Damageable.Team.AGENT and life.is_alive():
			team.append(life)
	return team


func _chase() -> Vector3:
	var found: Dictionary = most_alone(_team())
	var target: Damageable = found["target"]
	if target == null:
		return Vector3.ZERO
	var to: Vector3 = target.body().global_position - global_position
	to.y = 0.0
	var dist: float = maxf(to.length(), 0.001)
	var dir: Vector3 = to / dist
	_waited += 1
	var hunts: bool = _rest == 0 and (found["gap"] >= ALONE or _waited > PATIENCE)
	var blocked: bool = _wall_distance(dir, dist) < dist
	if hunts and dist <= _start_distance() and not blocked and target.claim_attack(self):
		_target = target
		_waited = 0
		_start_attack(dir)
		return Vector3.ZERO
	# Deu o bote: some correndo, e só depois volta a rondar.
	if _rest > stats.rest_frames - FLEE_FRAMES and dist < stats.keep_distance:
		_face(-dir)
		return _steer.steer(self, -dir, 2.0, stats.body_size.x * 0.5) * stats.move_speed
	_face(dir)
	if hunts or dist > stats.keep_distance + 2.0 or blocked:
		return _steer.steer(self, dir, dist, stats.body_size.x * 0.5) * stats.move_speed
	if is_on_wall():
		tactics.side = -tactics.side
	var side: Vector3 = dir.cross(Vector3.UP) * tactics.side
	var pull: float = clampf(dist - stats.keep_distance, -1.0, 1.0)
	return (side + dir * pull).normalized() * stats.move_speed * 0.7


func _end_attack() -> void:
	if is_attacking():
		_rest = stats.rest_frames
	super()


func _on_damaged(hit: AttackData, direction: Vector3, point: Vector3) -> void:
	_shown_left = REVEAL_FRAMES
	super(hit, direction, point)


func _let_go() -> void:
	fade = 0.0
	_damageable.hidden = false
	super()
