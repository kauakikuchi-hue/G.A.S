class_name WallGuard
extends RefCounted
## Impede que um aperto entre corpos empurre alguém para dentro de parede ou chão: quem
## entrou volta ao último lugar livre. E solta quem a física agarrou no próprio piso.

const CENTER: Vector3 = Vector3(0.0, 0.5, 0.0)
const LIFT: float = 0.02

var _last_free: Vector3 = Vector3.INF
var _query: PhysicsPointQueryParameters3D = PhysicsPointQueryParameters3D.new()


func keep_out(body: CharacterBody3D) -> void:
	_query.position = body.global_position + CENTER
	_query.collision_mask = WallSteer.WALLS
	var inside: bool = not (
		body.get_world_3d().direct_space_state.intersect_point(_query, 1).is_empty()
	)
	if not inside:
		_last_free = body.global_position
	elif _last_free.is_finite():
		body.global_position = _last_free


## Depois do `move_and_slide`: quem queria andar, está no chão, não tocou parede nenhuma e
## não saiu do lugar está agarrado no piso. Um pouco de folga solta.
static func unstick(body: CharacterBody3D, wanted: Vector3, before: Vector3) -> void:
	if wanted.length_squared() < 0.25 or body.is_on_wall() or not body.is_on_floor():
		return
	if body.global_position.distance_squared_to(before) < 0.0000001:
		body.global_position.y += LIFT
