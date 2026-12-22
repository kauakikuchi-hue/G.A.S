class_name EnemySupporter
extends EnemyCube
## Suporte: fica atrás, liga-se aos mutantes perto e corta metade do dano deles, e refaz os
## que caíram. Um golpe pesado interrompe o ritual. Sozinho, luta como pode.

## Um mutante voltou: quem cuida da sala o põe na conta.
signal raised(scene: PackedScene, spot: Vector3)

const RITUAL: int = 150
const RITUAL_REACH: float = 2.2
const CORPSE_FRAMES: int = 1200
const SCAN_EVERY: int = 15
const LINKS: int = 2
const LINK_REACH: float = 7.0
const LINK_COVER: float = 0.5
const COMPANY: float = 22.0
const BROKEN_REST: int = 180
const HEIGHT: Vector3 = Vector3(0.0, 0.7, 0.0)
const LINK_COLOR: Color = Color(0.85, 0.1, 0.12, 0.5)

var _corpses: Array[Dictionary] = []
var _known: Dictionary[EnemyCube, bool] = {}
var _wards: Array[EnemyCube] = []
var _links: Array[MeshInstance3D] = []
var _ritual_left: int = -1
var _rest: int = 0
var _company: bool = false


func _ready() -> void:
	super()
	var box: BoxMesh = BoxMesh.new()
	box.material = GasFx.material(LINK_COLOR)
	for i: int in LINKS:
		var link: MeshInstance3D = MeshInstance3D.new()
		link.mesh = box
		link.top_level = true
		link.visible = false
		link.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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


## Quem está vivo por perto, para proteger e para lembrar onde caiu.
func _scan() -> void:
	_company = false
	var near: Array[EnemyCube] = []
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: EnemyCube = node.get_parent() as EnemyCube
		if other == null or other == self or not other.is_alive():
			continue
		if other is EnemySupporter or other is EnemyBoss:
			continue
		var far: float = global_position.distance_to(other.global_position)
		if far > COMPANY:
			continue
		_company = _company or not other.asleep
		if not _known.has(other):
			_known[other] = true
			(node as Damageable).died.connect(_remember.bind(other))
		if far < LINK_REACH:
			near.append(other)
	near.sort_custom(
		func(a: EnemyCube, b: EnemyCube) -> bool:
			return (
				global_position.distance_squared_to(a.global_position)
				< global_position.distance_squared_to(b.global_position)
			)
	)
	_drop_wards()
	if asleep or is_staggered():
		return
	for other: EnemyCube in near.slice(0, LINKS):
		other.life.cover = LINK_COVER
		_wards.append(other)
	var now: int = SimClock.now()
	_corpses = _corpses.filter(func(c: Dictionary) -> bool: return now < int(c["until"]))


func _drop_wards() -> void:
	for other: EnemyCube in _wards:
		if is_instance_valid(other):
			other.life.cover = 1.0
	_wards.clear()


func _remember(fallen: EnemyCube) -> void:
	_known.erase(fallen)
	if not is_alive() or fallen.scene_file_path.is_empty():
		return
	(
		_corpses
		. append(
			{
				"scene": load(fallen.scene_file_path),
				"spot": fallen.global_position,
				"until": SimClock.now() + CORPSE_FRAMES,
			}
		)
	)


func _chase() -> Vector3:
	if casting:
		_cast()
		return Vector3.ZERO
	if not _corpses.is_empty() and _rest == 0:
		return _go_raise(_corpses[0]["spot"])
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
	var side: Vector3 = to.normalized().cross(Vector3.UP) * _circle_side
	if is_on_wall():
		_circle_side = -_circle_side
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
	if _corpses.is_empty():
		_ritual_left = -1
		return
	var spot: Vector3 = _corpses[0]["spot"]
	if _ritual_left % 30 == 0:
		GasFx.ring(get_parent(), spot, 1.4, SPARK_COLOR)
	_ritual_left -= 1
	if _ritual_left > 0:
		return
	_ritual_left = -1
	casting = false
	_rest = stats.rest_frames
	var corpse: Dictionary = _corpses.pop_front()
	raised.emit(corpse["scene"] as PackedScene, spot)


func _break_ritual() -> void:
	if casting:
		_corpses.pop_front()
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


func _on_died() -> void:
	_ritual_left = -1
	casting = false
	_drop_wards()
	super()


func _draw_links() -> void:
	for i: int in _links.size():
		var on: bool = i < _wards.size() and is_instance_valid(_wards[i]) and _wards[i].is_alive()
		_links[i].visible = on
		if not on:
			continue
		var from: Vector3 = global_position + HEIGHT
		var to: Vector3 = _wards[i].global_position + HEIGHT
		var length: float = from.distance_to(to)
		if length < 0.05:
			_links[i].visible = false
			continue
		_links[i].global_position = (from + to) * 0.5
		_links[i].global_basis = (
			Basis.looking_at((to - from) / length, Vector3.UP)
			* Basis.from_scale(Vector3(0.07, 0.07, length))
		)
