class_name EnemySupporter
extends EnemyCube
## Suporte: fica atrás, liga-se aos mutantes perto e corta metade do dano deles, e levanta na
## hora quem caiu. Um golpe pesado interrompe o ritual. Sozinho, luta como pode.

const RITUAL: int = 150
const RITUAL_REACH: float = 2.2
## Vida com que o ritual levanta um caído.
const RITUAL_HEALTH: float = 0.7
const SCAN_EVERY: int = 15
const LINKS: int = 2
const LINK_REACH: float = 7.0
const LINK_COVER: float = 0.5
const COMPANY: float = 22.0
const BROKEN_REST: int = 180
const HEIGHT: Vector3 = Vector3(0.0, 0.7, 0.0)
const LINK_COLOR: Color = Color(0.7, 0.08, 0.1)

## O caído que vai levantar.
var _patient: EnemyCube
var _wards: Array[EnemyCube] = []
var _links: Array[MeshInstance3D] = []
var _ritual_left: int = -1
var _rest: int = 0
var _company: bool = false


func _ready() -> void:
	super()
	for i: int in LINKS:
		var link: MeshInstance3D = EnemyCord.make(LINK_COLOR)
		add_child(link)
		_links.append(link)


func _exit_tree() -> void:
	_drop_wards()


func _physics_process(delta: float) -> void:
	_rest = maxi(_rest - 1, 0)
	if is_alive() and SimClock.now() % SCAN_EVERY == 0:
		_scan()
	super(delta)
	casting = _ritual_left >= 0
	_draw_links()


## Quem está por perto: protege os de pé e escolhe o caído mais perto.
func _scan() -> void:
	_company = false
	var near: Array[EnemyCube] = []
	var fallen: EnemyCube = null
	var fallen_far: float = COMPANY
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: EnemyCube = node.get_parent() as EnemyCube
		if other == null or other == self:
			continue
		if other is EnemySupporter or other is EnemyBoss:
			continue
		var far: float = global_position.distance_to(other.global_position)
		if other.life.is_fallen() and far < fallen_far:
			fallen = other
			fallen_far = far
		if far > COMPANY or not other.is_alive():
			continue
		_company = _company or not other.asleep
		if far < LINK_REACH:
			near.append(other)
	near.sort_custom(
		func(a: EnemyCube, b: EnemyCube) -> bool:
			return (
				global_position.distance_squared_to(a.global_position)
				< global_position.distance_squared_to(b.global_position)
			)
	)
	if not casting:
		_patient = fallen
	_drop_wards()
	if asleep or is_staggered():
		return
	for other: EnemyCube in near.slice(0, LINKS):
		other.life.cover = LINK_COVER
		_wards.append(other)


func _drop_wards() -> void:
	for other: EnemyCube in _wards:
		if is_instance_valid(other):
			other.life.cover = 1.0
	_wards.clear()


## Ainda no chão: quem levantou sozinho ou foi finalizado não conta mais.
func _has_patient() -> bool:
	return is_instance_valid(_patient) and _patient.life.is_fallen()


func _chase() -> Vector3:
	if casting:
		_cast()
		return Vector3.ZERO
	if _has_patient() and _rest == 0:
		return _go_raise(_patient.global_position)
	if not _company:
		return super()
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	var target: Damageable = nearest_agent(global_position, nodes, stats.sight)
	return _stay_behind(target) if target else Vector3.ZERO


## Atrás do tanque, se houver; senão, só mantém distância.
func _stay_behind(target: Damageable) -> Vector3:
	var to: Vector3 = target.body().global_position - global_position
	to.y = 0.0
	_face(to.normalized())
	var cover: Vector3 = shelter(target.body().global_position)
	if cover != Vector3.ZERO:
		return cover * stats.move_speed
	var side: Vector3 = to.normalized().cross(Vector3.UP) * tactics.side
	if is_on_wall():
		tactics.side = -tactics.side
	if to.length() < stats.keep_distance:
		return (side * 0.4 - to.normalized()).normalized() * stats.move_speed
	return side * stats.move_speed * 0.3


func _go_raise(spot: Vector3) -> Vector3:
	var to: Vector3 = spot - global_position
	to.y = 0.0
	var dist: float = maxf(to.length(), 0.001)
	_face(to / dist)
	if dist > RITUAL_REACH:
		return _steer.steer(self, to / dist, dist, stats.body_size.x * 0.5) * stats.move_speed
	_ritual_left = RITUAL
	Sfx.dress(_sfx_warn, &"warn_slam", -9.0)
	_sfx_warn.play()
	return Vector3.ZERO


func _cast() -> void:
	if not _has_patient():
		_ritual_left = -1
		return
	if _ritual_left % 30 == 0:
		GasFx.ring(get_parent(), _patient.global_position, 1.4, SPARK_COLOR)
	_ritual_left -= 1
	if _ritual_left > 0:
		return
	_ritual_left = -1
	casting = false
	_rest = stats.rest_frames
	_patient.fall.call_up(RITUAL_HEALTH)
	_patient = null


func _break_ritual() -> void:
	if casting:
		_rest = BROKEN_REST
	_ritual_left = -1
	casting = false


func stun(frames: int) -> void:
	_break_ritual()
	super(frames)


func _on_damaged(hit: AttackData, direction: Vector3, point: Vector3) -> void:
	if hit.staggers:
		_break_ritual()
	super(hit, direction, point)


func _let_go() -> void:
	_ritual_left = -1
	casting = false
	_drop_wards()
	super()


func _draw_links() -> void:
	for i: int in _links.size():
		var on: bool = i < _wards.size() and is_instance_valid(_wards[i]) and _wards[i].is_alive()
		_links[i].visible = on
		if on:
			EnemyCord.tie(_links[i], middle(), _wards[i].middle())
