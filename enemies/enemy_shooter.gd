class_name EnemyShooter
extends EnemyCube
## Atirador: mantém distância, segue o alvo com uma linha de mira e trava pouco antes de
## atirar. Parede no meio solta a mira; travada, dá para sair da linha.

const SCREEN_REACH: float = 9.0
const HEIGHT: Vector3 = Vector3(0.0, 0.5, 0.0)
## Paredes e agentes. Outros mutantes não param o tiro.
const SHOT_MASK: int = 5
const THIN: float = 0.09
const LOCKED: float = 0.22
const FIRED: float = 0.3
## Folga em volta da linha travada em que um agente ainda apanha.
const DANGER_WIDTH: float = 1.2
## Espera quando perde o alvo sem atirar.
const LOST_FRAMES: int = 25
const FADE_FRAMES: int = 8
## Alcançado a esta distância, ele para de fugir.
const CORNERED: float = 2.4

var _rest: int = 0
var _fired: bool = false
var _second: bool = false
var _beam: MeshInstance3D = MeshInstance3D.new()
var _beam_mat: StandardMaterial3D = StandardMaterial3D.new()


func _ready() -> void:
	super()
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _beam_mat
	_beam.mesh = box
	_beam.top_level = true
	_beam.visible = false
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)


## Se a linha já parou de seguir o alvo.
func is_locked() -> bool:
	return is_attacking() and _frame >= attack.startup_frames - attack.lock_frames


func frames_to_hit(target: Damageable) -> int:
	if not is_attacking() or _frame > attack.startup_frames:
		return -1
	var left: int = attack.startup_frames - _frame
	if not is_locked():
		return left if target == _target else -1
	var pos: Vector3 = target.body().global_position
	return left if AttackMath.in_lane(_center, _dir, pos, attack.reach, DANGER_WIDTH) else -1


func way_out(pos: Vector3) -> Vector3:
	var side: Vector3 = _dir.cross(Vector3.UP)
	return side if (pos - global_position).dot(side) >= 0.0 else -side


func _chase() -> Vector3:
	_rest = maxi(_rest - 1, 0)
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	var target: Damageable = nearest_agent(global_position, nodes, stats.sight)
	if target == null:
		return Vector3.ZERO
	var to: Vector3 = target.body().global_position - global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist < 0.001:
		return Vector3.ZERO
	var dir: Vector3 = to / dist
	if dist > attack.reach * 0.9 or _wall_distance(dir, dist) < dist:
		dir = _steer.steer(self, dir, dist, stats.body_size.x * 0.5)
		_face(dir)
		return dir * stats.move_speed
	var ready_to_aim: bool = _rest == 0 and _is_on_screen() and _is_free(target)
	if ready_to_aim and target.claim_attack(self):
		_target = target
		_start_attack(dir)
		return Vector3.ZERO
	_face(dir)
	var cover: Vector3 = shelter(target.body().global_position)
	return cover * stats.move_speed if cover != Vector3.ZERO else _reposition(dir, dist)


## Ninguém leva tiro de quem não dá para ver.
func _is_on_screen() -> bool:
	if Online.on():
		return _is_near_people()
	var camera: Camera3D = get_viewport().get_camera_3d()
	return camera == null or camera.is_position_in_frustum(global_position + HEIGHT)


## No online cada máquina tem a sua câmera; vale a distância até qualquer jogador.
func _is_near_people() -> bool:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var agent: AgentCube = node.get_parent() as AgentCube
		if agent and agent.is_player:
			if agent.global_position.distance_to(global_position) < SCREEN_REACH:
				return true
	return false


## Um atirador por vez em cada agente.
func _is_free(target: Damageable) -> bool:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: EnemyShooter = node.get_parent() as EnemyShooter
		if other and other != self and other.is_attacking() and other._target == target:
			return false
	return true


## Recua se o alvo chegou perto, mas não foge de quem o alcançou; senão, anda
## de lado para não atirar do mesmo lugar.
func _reposition(dir: Vector3, dist: float) -> Vector3:
	if is_on_wall() and get_wall_normal().dot(dir.cross(Vector3.UP) * _circle_side) < -0.3:
		_circle_side = -_circle_side
	var side: Vector3 = dir.cross(Vector3.UP) * _circle_side
	if dist < CORNERED:
		return Vector3.ZERO
	if dist < stats.keep_distance:
		return (side * 0.5 - dir).normalized() * stats.move_speed
	return side * stats.move_speed * 0.7


func _start_attack(dir: Vector3) -> void:
	_frame = 0
	_fired = false
	_second = false
	_dir = dir
	_center = global_position
	_face(dir)
	Sfx.dress(_sfx_warn, &"warn_shot", -11.0)
	_sfx_warn.play()


func _step_attack() -> void:
	match AttackTimeline.phase_at(attack, _frame):
		AttackTimeline.Phase.STARTUP:
			if not is_locked() and not _follow_target():
				_end_attack()
				return
			_center = global_position
			_update_tell(float(_frame) / attack.startup_frames)
			set_pose(Vector3(1.0, 1.0, 1.0 - 0.15 * _frame / attack.startup_frames))
			var blink: bool = is_locked() and _frame % 4 < 2
			_place_beam(LOCKED if is_locked() else THIN, 1.0 if blink else 0.6, _cast())
		AttackTimeline.Phase.ACTIVE:
			if not _fired:
				_fire()
		AttackTimeline.Phase.RECOVERY:
			if _shoots_again():
				return
			var since: int = _frame - attack.startup_frames - attack.active_frames
			_beam_mat.albedo_color.a = 1.0 - float(since) / FADE_FRAMES
			_beam.visible = since < FADE_FRAMES
			_body.scale = _body.scale.lerp(Vector3.ONE, 0.12)
		AttackTimeline.Phase.IDLE:
			_end_attack()
			return
	_frame += 1


## Mutação Olho duplo: volta a mirar por menos tempo e atira de novo.
func _shoots_again() -> bool:
	if _second or not mutation.is_mutated():
		return false
	_second = true
	_fired = false
	_frame = attack.startup_frames - EnemyMutation.DATA.second_shot_frames
	return true


## Falso quando o alvo caiu, fugiu ou entrou atrás de uma parede.
func _follow_target() -> bool:
	if not is_instance_valid(_target) or not _target.is_alive():
		return false
	var to: Vector3 = _target.body().global_position - global_position
	to.y = 0.0
	var dist: float = to.length()
	if dist < 0.001:
		return true
	if dist > attack.reach * 1.2 or _wall_distance(to / dist, dist) < dist:
		return false
	_dir = to / dist
	_face(_dir)
	return true


func _fire() -> void:
	_fired = true
	_update_tell(0.0)
	set_pose(Vector3(1.1, 0.9, 1.3))
	Sfx.dress(_sfx_slam, &"laser", -9.0)
	_sfx_slam.play()
	var hit: Dictionary = _cast()
	_place_beam(FIRED, 1.0, hit)
	if hit.is_empty():
		return
	var point: Vector3 = hit["position"]
	HitSpark.spawn(get_parent(), point, SPARK_COLOR, 1.2, -_dir)
	var target: Damageable = AgentAim.damageable_of(hit)
	if target and target.can_be_hit():
		target.take_hit(attack, _dir, point)


func _end_attack() -> void:
	if is_attacking():
		_rest = stats.rest_frames if _fired else LOST_FRAMES
	_beam.visible = false
	super()


func _cast() -> Dictionary:
	var from: Vector3 = global_position + HEIGHT
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + _dir * attack.reach, SHOT_MASK
	)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _place_beam(width: float, alpha: float, hit: Dictionary) -> void:
	var from: Vector3 = global_position + HEIGHT
	var to: Vector3 = from + _dir * attack.reach
	if not hit.is_empty():
		to = hit["position"]
	var length: float = maxf(from.distance_to(to), 0.01)
	_beam.visible = true
	_beam_mat.albedo_color = Color(SPARK_COLOR, alpha)
	_beam.global_position = (from + to) * 0.5
	_beam.global_basis = (
		Basis.looking_at(_dir, Vector3.UP) * Basis.from_scale(Vector3(width, width, length))
	)
