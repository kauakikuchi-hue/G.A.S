class_name AgentCube
extends CharacterBody3D
## Agente do protótipo (um cubo). Lê o mapa de ações quando é o jogador.

@export var stats: AgentStats
@export var camera_path: NodePath
@export var is_player: bool = true
## Número e nota do agente, ex.: "1A".
@export var tag: String = "1A"

## Congela só este agente por alguns quadros no acerto.
var hitstop: HitstopClock = HitstopClock.new()
## Fração da velocidade de andar (o golpe reduz enquanto acontece).
var move_multiplier: float = 1.0
## Velocidade somada por fora (passo à frente do golpe, empurrão).
var extra_velocity: Vector3 = Vector3.ZERO

var _camera: IsoCamera
var _spawn: Vector3 = Vector3.ZERO
var _down_left: int = 0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

@onready var _body: Node3D = $Body
@onready var _marker: AgentMarker = $Marker
@onready var _attack: AgentAttack = $Attack
@onready var _shot: AgentShot = $Shot
@onready var _damageable: Damageable = $Damageable
@onready var _flash: HitFlash = $HitFlash


func _ready() -> void:
	if stats == null:
		stats = AgentStats.new()
	if not camera_path.is_empty():
		_camera = get_node_or_null(camera_path) as IsoCamera
	_marker.setup(is_player, tag)
	_spawn = global_position
	_damageable.revive(stats.max_health)
	_damageable.damaged.connect(_on_damaged)
	_damageable.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	if is_down():
		_tick_down()
		return
	if hitstop.tick():
		return
	var input: Vector2 = Vector2.ZERO
	if is_player:
		input = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var yaw: float = _camera.get_yaw_deg() if _camera else 45.0
	var dir: Vector3 = MovementMath.input_to_world(input, yaw)
	var wanted: Vector3 = dir * stats.move_speed * move_multiplier
	velocity = MovementMath.step_velocity(
		velocity, wanted, stats.acceleration, stats.deceleration, delta
	)
	if not is_on_floor():
		velocity.y -= _gravity * delta
	var walk: Vector3 = velocity
	velocity += extra_velocity
	move_and_slide()
	velocity = Vector3(walk.x, velocity.y, walk.z)
	if not _shot.is_aiming() and not _attack.is_attacking():
		_face(dir, delta)


## Direção para onde o agente está virado, no chão.
func facing() -> Vector3:
	return -_body.global_basis.z.normalized()


## Vira na hora para uma direção do chão (golpe e mira).
func face_now(dir: Vector3) -> void:
	_body.rotation.y = atan2(-dir.x, -dir.z)


func is_attacking() -> bool:
	return _attack.is_attacking()


func get_camera() -> IsoCamera:
	return _camera


func is_down() -> bool:
	return not _damageable.is_alive()


func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	hitstop.add_frames(hit.hitstop_frames)
	velocity += direction * hit.knockback
	_flash.flash()
	if _camera:
		_camera.add_trauma(hit.shake_trauma, direction)


## Cai deitado, sem agir, até voltar no ponto de início.
func _on_died() -> void:
	_attack.cancel()
	_shot.cancel()
	_down_left = stats.respawn_frames
	velocity = Vector3.ZERO
	_body.rotation.x = PI * 0.5


func _tick_down() -> void:
	_down_left -= 1
	if _down_left > 0:
		return
	global_position = _spawn
	_body.rotation.x = 0.0
	_damageable.revive()


func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var wanted: float = atan2(-dir.x, -dir.z)
	var weight: float = 1.0 - exp(-stats.turn_sharpness * delta)
	_body.rotation.y = lerp_angle(_body.rotation.y, wanted, weight)
