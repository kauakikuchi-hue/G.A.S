class_name AgentFinish
extends Node
## Finaliza um mutante caído ao lado: anda até ele, atira e empurra quem está em volta.
## Protegido do começo ao fim. Só quem é comandado por gente começa.

signal started(enemy: EnemyCube)
signal landed(enemy: EnemyCube)
## A arma disparou; só nas finalizações de tiro.
signal fired

const DATA: FinishData = preload("res://data/finish.tres")
## Volume da arma e, junto dela, do impacto no corpo.
const SHOT_DB: float = -3.0
const THUD_DB: float = -6.0
const BLOW_DB: float = 2.0
## Quanto da chegada pode ser ao longo do corpo: o resto é de lado, para não pisar nas pernas.
const ALONG: float = 0.35
const WAIST: Vector3 = Vector3(0.0, 0.5, 0.0)
const CAMERA: IsoCameraSettings = preload("res://data/camera_iso.tres")
## Quem chega assim de perto da linha do corpo (pés ou cabeça) escolhe o lado pela câmera.
const FREE_SIDE: float = 0.5
## Metros do agente que o corpo pode tapar sem estragar a cena: até a cintura.
const HIDDEN: float = 0.5

var finisher: FinisherData = preload("res://data/finishers/tiro.tres")

var _frame: int = -1
var _guard_left: int = 0
var _enemy: EnemyCube
## Onde o agente para, onde o tronco do caído fica e onde o golpe entra.
var _spot: Vector3 = Vector3.ZERO
var _lying: Vector3 = Vector3.ZERO
var _point: Vector3 = Vector3.ZERO

@onready var _agent: AgentCube = get_parent() as AgentCube


func is_active() -> bool:
	return _frame >= 0


## Apontando ou atirando no caído agora.
func is_shooting() -> bool:
	return is_active() and finisher.shoots


## Onde o golpe ou o tiro entra no corpo.
func point() -> Vector3:
	return _point


## O som principal: o da arma, se é tiro.
func sound() -> StringName:
	return _agent.shot.magazine.data.sound if finisher.shoots else finisher.sound


## Quadro da finalização em curso, ou -1.
func frame() -> int:
	return _frame


## O caído que o golpe finalizaria agora: ao alcance e o mais perto da mira.
func candidate() -> EnemyCube:
	var best: EnemyCube = null
	var best_angle: float = INF
	var aim: AgentAim = _agent.get_node("Aim")
	var dir: Vector3 = _direction(aim)
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		if life == null or not life.is_fallen():
			continue
		var enemy: EnemyCube = life.body() as EnemyCube
		if enemy == null or enemy.fall.held:
			continue
		# Vale o corpo inteiro: dos pés, onde ele estava, até o tronco.
		var here: Vector3 = _agent.global_position
		var to: Vector3 = (
			Geometry3D.get_closest_point_to_segment(here, enemy.drop.stood, enemy.global_position)
			- here
		)
		to.y = 0.0
		var reach: float = DATA.reach + enemy.stats.body_size.x * 0.5
		if not AttackMath.in_arc(Vector3.ZERO, dir, to, reach, DATA.cone_deg):
			continue
		var angle: float = dir.angle_to(to) if to.length() > 0.05 else 0.0
		if angle < best_angle and aim.can_see(enemy):
			best = enemy
			best_angle = angle
	return best


## Falso se não há caído ao alcance ou o agente não pode agora.
func try_start() -> bool:
	if is_active() or not _agent.driven or _agent.is_down() or _agent.is_dodging():
		return false
	if _agent.bind.is_held():
		return false
	var enemy: EnemyCube = candidate()
	if enemy == null:
		return false
	_agent.idle.act()
	_agent.interrupt_actions()
	_enemy = enemy
	_enemy.fall.held = true
	_frame = 0
	_guard_left = 0
	_agent.damageable.shielded = true
	_lying = enemy.drop.rest()
	_spot = _beside(enemy, _gap(enemy))
	_look()
	started.emit(enemy)
	return true


## Velocidade deste quadro. Chamado pelo agente enquanto dura; a pausa do impacto o segura.
func step() -> Vector3:
	var left: int = finisher.approach_frames - _frame
	var walk: Vector3 = Vector3.ZERO
	if left > 0:
		walk = (_spot - _agent.global_position) / left * Engine.physics_ticks_per_second
		walk.y = 0.0
	if _frame <= DATA.impact_frame:
		_look()
	if _frame == DATA.impact_frame:
		_land()
	_frame += 1
	if _frame >= DATA.frames:
		_frame = -1
		_guard_left = DATA.guard_after
	return walk


func _physics_process(_delta: float) -> void:
	if _agent.is_player and not is_active() and not _agent.is_down():
		var next: EnemyCube = candidate()
		if next:
			next.fall.want()
	if _guard_left > 0:
		_guard_left -= 1
		if _guard_left == 0:
			_agent.damageable.shielded = false


## Do meio do corpo até os pés do agente; arma comprida pede mais espaço.
func _gap(enemy: EnemyCube) -> float:
	var room: float = _agent.shot.magazine.data.finish_room if finisher.shoots else 0.0
	return enemy.stats.body_size.x * 0.5 + finisher.stand_off + room


## Ao lado do tronco, do lado em que o agente já está; se ali tem parede, do outro. Vindo dos
## pés, tanto faz: fica onde a câmera mostra os dois.
func _beside(enemy: EnemyCube, gap: float) -> Vector3:
	var away: Vector3 = _agent.global_position - _lying
	away.y = 0.0
	away = away.normalized() if away.length() > 0.05 else -_agent.facing()
	var axis: Vector3 = enemy.drop.toward
	var side: Vector3 = axis.cross(Vector3.UP)
	var lean: float = side.dot(away)
	if absf(lean) < FREE_SIDE:
		lean = side.dot(_shown_side(enemy.stats.lie_height, gap))
	if lean < 0.0:
		side = -side
	var along: float = clampf(axis.dot(away), -ALONG, ALONG)
	var share: float = sqrt(1.0 - along * along)
	for way: Vector3 in [side, -side]:
		var spot: Vector3 = _lying + (way * share + axis * along) * gap
		if _is_open(spot):
			return spot
	return _lying + (side * share + axis * along) * gap


## Atrás do corpo baixo, de frente para a câmera; na frente do corpo alto, que taparia o agente.
func _shown_side(height: float, gap: float) -> Vector3:
	var front: Vector3 = IsoCamera.compute_offset(0.0, CAMERA.yaw_deg, 1.0)
	var hidden: float = height - gap * tan(deg_to_rad(CAMERA.pitch_deg))
	return front if hidden > HIDDEN else -front


func _is_open(spot: Vector3) -> bool:
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		_lying + WAIST, spot + WAIST, WallSteer.WALLS
	)
	return _agent.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()


## De frente para o corpo; a mira acompanha o tronco dele.
func _look() -> void:
	var to: Vector3 = _lying - _agent.global_position
	to.y = 0.0
	if to.length() > 0.1:
		_agent.face_now(to)
	if is_instance_valid(_enemy):
		_point = _enemy.middle()


func _land() -> void:
	if is_instance_valid(_enemy):
		var middle: Vector3 = _enemy.global_position
		_enemy.life.finish()
		landed.emit(_enemy)
		var world: Node = _agent.get_parent()
		HitSpark.spawn(world, _point, HitSpark.COLOR_PLAYER, finisher.spark)
		GasFx.ring(world, middle, DATA.push_radius, HitSpark.COLOR_PLAYER)
		_sound_off(world)
		_push_away(middle)
	_enemy = null
	_agent.hitstop.add_frames(DATA.hitstop)
	Rumble.pulse(_agent, Rumble.HEAVY)
	if _agent.camera:
		_agent.camera.add_trauma(DATA.shake, _agent.facing())


func _sound_off(world: Node) -> void:
	if not finisher.shoots:
		Sfx.once(world, finisher.sound, BLOW_DB)
		return
	Sfx.once(world, sound(), SHOT_DB)
	Sfx.once(world, finisher.sound, THUD_DB)
	fired.emit()


## Abre espaço em volta de quem finalizou.
func _push_away(middle: Vector3) -> void:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: EnemyCube = node.get_parent() as EnemyCube
		# Chefe não é empurrado por finalização de outro.
		if other == null or other == _enemy or not other.is_alive() or not other.hold.allowed:
			continue
		var to: Vector3 = other.global_position - middle
		to.y = 0.0
		if to.length() <= DATA.push_radius:
			var dir: Vector3 = to.normalized() if to.length() > 0.05 else _agent.facing()
			other.wake()
			other.stun(DATA.push_frames)
			other.velocity += dir * DATA.push_speed


## Com cursor ou IA, a mira; no controle, para onde o corpo está virado.
func _direction(aim: AgentAim) -> Vector3:
	if aim.uses_pointer or aim.forced_direction != Vector3.ZERO:
		return aim.direction()
	return _agent.facing()
