class_name EnemyTactics
extends RefCounted
## Como cada ameaça age quando não está batendo: o passeio de quem não viu ninguém, o susto de
## quem viu e a espera pela vez. Só usa o relógio da simulação, lugares e o número do corpo.

const DATA: TacticsData = preload("res://data/tactics.tres")
## Giro que espalha os rumos do passeio sem repetir.
const SPREAD: float = 2.39996
const ARRIVED: float = 0.15
## Um por vez: aqui perto, quem mais cerca o mesmo alvo conta.
const CROWD: float = 9.0

## Número deste corpo no bando; muda o ritmo, o lado e a hora de cada um.
var serial: int = 0
var side: float = 1.0

var _enemy: EnemyCube
var _home: Vector3 = Vector3.ZERO
var _react_left: int = 0
var _wait_until: int = 0
## Quadros que já gastou nesta chegada tentando as costas do alvo.
var _sneaked: int = 0


func _init(enemy: EnemyCube) -> void:
	_enemy = enemy


func enlist(number: int) -> void:
	serial = number
	side = 1.0 if number % 2 == 0 else -1.0


## O bando não corre todo igual: cada um é um pouco mais rápido ou mais lento.
func pace() -> float:
	return 1.0 + DATA.pace_spread * float((serial * 2 + 2) % 5 - 2) * 0.5


func settle(home: Vector3) -> void:
	_home = home


## Distância livre até uma parede nessa direção (personagens não contam).
func free_run(dir: Vector3, reach: float) -> float:
	var from: Vector3 = _enemy.global_position + Vector3.UP * 0.5
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + dir * reach, EnemyCube.WALLS_ONLY
	)
	var hit: Dictionary = _enemy.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return reach
	var spot: Vector3 = hit["position"]
	return from.distance_to(spot)


## Dorme pesado: não passeia.
func dozes() -> bool:
	return not _enemy.stats.wanders or _seed() % DATA.doze_every == 0


## Velocidade do passeio de quem ainda não percebeu a equipe.
func wander() -> Vector3:
	if dozes():
		return Vector3.ZERO
	var beat: int = (SimClock.now() + _seed() * 37) / DATA.wander_every
	var angle: float = beat * SPREAD + _seed()
	var far: float = DATA.wander_radius * (0.35 + 0.65 * absf(sin(beat * 1.7 + serial)))
	var to: Vector3 = _home + Vector3(cos(angle), 0.0, sin(angle)) * far - _enemy.global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist < ARRIVED:
		return Vector3.ZERO
	var dir: Vector3 = to / dist
	if _clear_ahead(dir, dist + _enemy.stats.body_size.z * 0.5):
		return dir * DATA.wander_speed
	return Vector3.ZERO


## Percebeu alguém: cada um leva o seu tempo.
func startle() -> void:
	if _enemy.stats.wanders:
		var share: float = fposmod(_seed() * 0.618034, 1.0)
		_react_left = roundi(lerpf(DATA.react_min, DATA.react_max, share))


func is_startled() -> bool:
	return _react_left > 0


func tick_startle() -> void:
	_react_left -= 1


func start_wait() -> void:
	_wait_until = SimClock.now() + DATA.wait_frames


func stop_wait() -> void:
	_wait_until = 0


func is_waiting() -> bool:
	return SimClock.now() < _wait_until


## Do corpo até o ponto para onde vai, com o alvo a `to`: o bando abre em leque, e quem dá a volta
## procura as costas. Perto, ou sem chão livre, vai reto.
func approach(target: Damageable, to: Vector3) -> Vector3:
	var flanks: bool = _enemy.stats.wait == EnemyStats.Wait.FLANK
	if to.length() < (DATA.flank_distance - 0.2 if flanks else DATA.open_from):
		_sneaked = 0
		return to
	var goal: Vector3 = to
	if _enemy.stats.wait == EnemyStats.Wait.SURROUND:
		var turn: float = deg_to_rad(DATA.fan_deg) * float(serial % 3 - 1)
		goal = to - to.normalized().rotated(Vector3.UP, turn) * DATA.feint_distance
	elif flanks and _sneaked < DATA.sneak_frames:
		_sneaked += 1
		goal = _flank(target) * DATA.flank_distance
	if goal.length() < 0.5 or not _clear_ahead(goal.normalized(), goal.length()):
		return to
	return goal


## Velocidade de quem espera a vez, na direção `dir` do alvo. `strike`: de onde o golpe sai.
func wait_turn(target: Damageable, dir: Vector3, dist: float, strike: float) -> Vector3:
	if _enemy.is_on_wall():
		side = -side
	var speed: float = _enemy.stats.move_speed
	match _enemy.stats.wait:
		EnemyStats.Wait.SURROUND:
			return _surround(target, dir, dist) * speed
		EnemyStats.Wait.RUN_UP:
			return _run_up(dir, dist, strike * DATA.run_up) * speed
		EnemyStats.Wait.SCREEN:
			return _screen(target, dir, dist) * speed
		EnemyStats.Wait.FLANK:
			return _flank(target) * speed
	return _circle(dir, dist, DATA.circle_distance) * speed * DATA.circle_speed


func _circle(dir: Vector3, dist: float, radius: float) -> Vector3:
	var pull: float = clampf(dist - radius, -1.0, 1.0)
	return (dir.cross(Vector3.UP) * side + dir * pull).normalized()


## Abre para o lado vazio do cerco e, de vez em quando, finge que vai entrar.
func _surround(target: Damageable, dir: Vector3, dist: float) -> Vector3:
	var beat: int = (SimClock.now() + serial * 53) % DATA.feint_every
	if beat < DATA.feint_frames:
		return dir if dist > DATA.feint_distance else Vector3.ZERO
	var nearest: float = PI
	var center: Vector3 = target.body().global_position
	for other: EnemyCube in _around(center):
		var there: Vector3 = other.global_position - center
		var angle: float = (-dir).signed_angle_to(Vector3(there.x, 0.0, there.z), Vector3.UP)
		if absf(angle) < absf(nearest):
			nearest = angle
	if absf(nearest) > deg_to_rad(DATA.gap_deg):
		var pull: float = dist - DATA.circle_distance
		return (
			dir * clampf(pull, -1.0, 1.0) * DATA.circle_speed if absf(pull) > 0.4 else Vector3.ZERO
		)
	# `side` 1 anda para a direita de quem olha o alvo: o ângulo visto de cima cresce.
	side = -1.0 if nearest > 0.0 else 1.0
	return _circle(dir, dist, DATA.circle_distance) * DATA.circle_speed


## Volta até ter chão para correr, de frente para o alvo.
func _run_up(dir: Vector3, dist: float, room: float) -> Vector3:
	if dist < room and _clear_ahead(-dir, 1.0):
		return -dir * DATA.circle_speed
	return _circle(dir, dist, room) * DATA.circle_speed * 0.6


## Para entre o alvo e o companheiro frágil mais perto; sem nenhum, segura o lugar.
func _screen(target: Damageable, dir: Vector3, dist: float) -> Vector3:
	var weak: EnemyCube = _fragile()
	if weak == null:
		var gap: float = dist - DATA.screen_distance
		return dir * clampf(gap, -1.0, 1.0) * DATA.screen_speed if absf(gap) > 0.4 else Vector3.ZERO
	var from: Vector3 = target.body().global_position
	var line: Vector3 = weak.global_position - from
	line.y = 0.0
	var spot: Vector3 = from + line.normalized() * minf(DATA.screen_distance, line.length() * 0.6)
	var to: Vector3 = spot - _enemy.global_position
	to.y = 0.0
	return to.limit_length(1.0) * DATA.screen_speed if to.length() > 0.4 else Vector3.ZERO


## Dá a volta até as costas do alvo, sem passar por dentro dele.
func _flank(target: Damageable) -> Vector3:
	var agent: AgentCube = target.body() as AgentCube
	var center: Vector3 = target.body().global_position
	var behind: Vector3 = -agent.facing() if agent else Vector3.BACK
	var here: Vector3 = _enemy.global_position - center
	here.y = 0.0
	var left: float = here.signed_angle_to(behind, Vector3.UP)
	if absf(left) < 0.3:
		var gap: float = here.length() - DATA.flank_distance
		return -here.normalized() * clampf(gap, -1.0, 1.0) if absf(gap) > 0.4 else Vector3.ZERO
	var next: Vector3 = here.normalized().rotated(Vector3.UP, clampf(left, -0.6, 0.6))
	var to: Vector3 = next * DATA.flank_distance - here
	return to.normalized() * DATA.flank_speed


func _clear_ahead(dir: Vector3, reach: float) -> bool:
	return free_run(dir, reach) >= reach


func _around(center: Vector3) -> Array[EnemyCube]:
	var found: Array[EnemyCube] = []
	for node: Node in _enemy.get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: EnemyCube = node.get_parent() as EnemyCube
		if other == null or other == _enemy or not other.is_alive() or other.asleep:
			continue
		if other.global_position.distance_to(center) < CROWD:
			found.append(other)
	return found


func _fragile() -> EnemyCube:
	var best: EnemyCube = null
	var least: float = CROWD
	for other: EnemyCube in _around(_enemy.global_position):
		var far: float = other.global_position.distance_to(_enemy.global_position)
		if other.stats.keep_distance > 0.0 and far < least:
			best = other
			least = far
	return best


func _seed() -> int:
	return serial + absi(roundi(_home.x * 7.0)) + absi(roundi(_home.z * 13.0))
