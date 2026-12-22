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
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

@onready var _body: Node3D = $Body
@onready var _marker: AgentMarker = $Marker


func _ready() -> void:
	if stats == null:
		stats = AgentStats.new()
	if not camera_path.is_empty():
		_camera = get_node_or_null(camera_path) as IsoCamera
	_marker.setup(is_player, tag)


func _physics_process(delta: float) -> void:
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
	_face(dir, delta)


## Direção para onde o agente está virado, no chão.
func facing() -> Vector3:
	return -_body.global_basis.z.normalized()


func get_camera() -> IsoCamera:
	return _camera


func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var wanted: float = atan2(-dir.x, -dir.z)
	var weight: float = 1.0 - exp(-stats.turn_sharpness * delta)
	_body.rotation.y = lerp_angle(_body.rotation.y, wanted, weight)
