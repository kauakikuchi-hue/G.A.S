class_name IsoCamera
extends Camera3D
## Câmera isométrica fixa que segue o alvo suavemente.

@export var settings: IsoCameraSettings
@export var target_path: NodePath

var _target: Node3D
var _offset: Vector3 = Vector3.ZERO


## Posição da câmera relativa ao alvo, a partir de inclinação, giro e distância.
static func compute_offset(pitch_deg: float, yaw_deg: float, dist: float) -> Vector3:
	var pitch: float = deg_to_rad(pitch_deg)
	var back: Vector3 = Vector3.BACK.rotated(Vector3.UP, deg_to_rad(yaw_deg))
	return (back * cos(pitch) + Vector3.UP * sin(pitch)) * dist


func _ready() -> void:
	if settings == null:
		settings = IsoCameraSettings.new()
	projection = PROJECTION_ORTHOGONAL
	size = settings.ortho_size
	_offset = compute_offset(settings.pitch_deg, settings.yaw_deg, settings.distance)
	if not target_path.is_empty():
		_target = get_node_or_null(target_path) as Node3D
	var focus: Vector3 = _target.global_position if _target else Vector3.ZERO
	look_at_from_position(focus + _offset, focus, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _target == null:
		return
	var wanted: Vector3 = _target.global_position + _offset
	var weight: float = 1.0 - exp(-settings.follow_sharpness * delta)
	global_position = global_position.lerp(wanted, weight)


## Giro da câmera em graus, usado para transformar a entrada em direção no mundo.
func get_yaw_deg() -> float:
	return settings.yaw_deg if settings else 45.0
