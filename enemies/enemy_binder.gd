class_name EnemyBinder
extends EnemyCube
## Controlador de grupo: fecha um círculo em volta de um agente. Prende quem está no centro,
## puxa e deixa lento quem está junto. Qualquer dano nele solta o preso.

const SLOW_FRAMES: int = 120
## Espera quando perde o alvo sem fechar o círculo.
const LOST_FRAMES: int = 30
const HEIGHT: Vector3 = Vector3(0.0, 0.4, 0.0)
const TETHER_WIDTH: float = 0.16

var _rest: int = 0
var _closed: bool = false
var _prisoner: AgentCube
var _tether: MeshInstance3D = MeshInstance3D.new()


func _ready() -> void:
	super()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE
	box.material = GasFx.material(Color(SPARK_COLOR, 0.85))
	_tether.mesh = box
	_tether.top_level = true
	_tether.visible = false
	_tether.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tether)


func prisoner() -> AgentCube:
	return _prisoner


func release() -> void:
	if is_instance_valid(_prisoner):
		_prisoner.bind.release()
		_rest = stats.rest_frames
	_prisoner = null
	_tether.visible = false


func stun(frames: int) -> void:
	release()
	super(frames)


func _physics_process(delta: float) -> void:
	super(delta)
	_update_tether()


func _chase() -> Vector3:
	if _prisoner:
		return Vector3.ZERO
	_rest = maxi(_rest - 1, 0)
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	var target: Damageable = nearest_agent(global_position, nodes, stats.sight)
	if target == null:
		return Vector3.ZERO
	var to: Vector3 = target.body().global_position - global_position
	to.y = 0.0
	var dist: float = maxf(to.length(), 0.001)
	var dir: Vector3 = to / dist
	if dist > stats.attack_distance or _wall_distance(dir, dist) < dist:
		dir = _steer.steer(self, dir, dist, stats.body_size.x * 0.5)
		_face(dir)
		return dir * stats.move_speed
	if _rest == 0 and _is_free(target) and target.claim_attack(self):
		_target = target
		_start_attack(dir)
		return Vector3.ZERO
	return _wait_turn(target, dir, dist)


## Entre uma prisão e outra: atrás do tanque, ou longe do alvo.
func _wait_turn(target: Damageable, dir: Vector3, dist: float) -> Vector3:
	_face(dir)
	var cover: Vector3 = shelter(target.body().global_position)
	if cover != Vector3.ZERO:
		return cover * stats.move_speed
	var side: Vector3 = dir.cross(Vector3.UP) * _circle_side
	if dist < stats.keep_distance:
		return (side * 0.4 - dir).normalized() * stats.move_speed
	return side * stats.move_speed * 0.4


## Um controlador por vez em cada agente, e nunca em quem já está preso.
func _is_free(target: Damageable) -> bool:
	var agent: AgentCube = target.body() as AgentCube
	if agent and agent.bind.is_held():
		return false
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: EnemyBinder = node.get_parent() as EnemyBinder
		if other and other != self and other.is_attacking() and other._target == target:
			return false
	return true


func _start_attack(dir: Vector3) -> void:
	super(dir)
	_closed = false
	_center = _target.body().global_position
	_warning.show_at(_center, attack.reach)


func _step_attack() -> void:
	if _frame <= attack.startup_frames - attack.lock_frames and not _follow_target():
		_end_attack()
		return
	super()


## Falso quando o alvo caiu, fugiu ou entrou atrás de uma parede.
func _follow_target() -> bool:
	if not is_instance_valid(_target) or not _target.is_alive():
		return false
	var to: Vector3 = _target.body().global_position - global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist < 0.001:
		return true
	var dir: Vector3 = to / dist
	if dist > stats.attack_distance * 1.4 or _wall_distance(dir, dist) < dist:
		return false
	_center = _target.body().global_position
	_face(dir)
	_warning.follow(_center)
	return true


func _check_hits() -> void:
	if _closed:
		return
	_closed = true
	var caught: Array[AgentCube] = []
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var agent: AgentCube = node.get_parent() as AgentCube
		if agent and agent.damageable.can_be_hit() and _reaches(agent.global_position):
			caught.append(agent)
	caught.sort_custom(_is_closer)
	for agent: AgentCube in caught:
		var pull: Vector3 = _center - agent.global_position
		pull.y = 0.0
		pull = pull.normalized() if pull.length() > 0.3 else Vector3.ZERO
		agent.damageable.take_hit(attack, pull, agent.global_position + HEIGHT)
		if agent.is_down():
			continue
		if _prisoner == null and agent.bind.hold(self, stats.hold_frames):
			_prisoner = agent
		else:
			agent.bind.slow(SLOW_FRAMES)


func _is_closer(a: AgentCube, b: AgentCube) -> bool:
	return (
		a.global_position.distance_squared_to(_center)
		< b.global_position.distance_squared_to(_center)
	)


func _end_attack() -> void:
	if is_attacking():
		_rest = stats.rest_frames if _closed else LOST_FRAMES
	super()


func _on_damaged(hit: AttackData, direction: Vector3, point: Vector3) -> void:
	release()
	super(hit, direction, point)


func _update_tether() -> void:
	if _prisoner == null:
		return
	if not is_instance_valid(_prisoner) or _prisoner.bind.captor() != self:
		release()
		return
	var from: Vector3 = global_position + HEIGHT
	var to: Vector3 = _prisoner.global_position + HEIGHT
	var length: float = from.distance_to(to)
	if length < 0.05:
		return
	_tether.visible = true
	_tether.global_position = (from + to) * 0.5
	_tether.global_basis = (
		Basis.looking_at((to - from) / length, Vector3.UP)
		* Basis.from_scale(Vector3(TETHER_WIDTH, TETHER_WIDTH, length))
	)
