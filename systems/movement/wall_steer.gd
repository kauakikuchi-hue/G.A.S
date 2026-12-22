class_name WallSteer
extends RefCounted
## Desvio simples de parede: escorrega sempre para o mesmo lado até o caminho abrir.

const WALLS: int = 1

var _side: float = 0.0


func steer(body: CharacterBody3D, dir: Vector3, distance: float) -> Vector3:
	var from: Vector3 = body.global_position + Vector3.UP * 0.5
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + dir * distance, WALLS
	)
	if body.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
		_side = 0.0
		return dir
	if not body.is_on_wall():
		return dir
	var normal: Vector3 = body.get_wall_normal()
	var along: Vector3 = normal.cross(Vector3.UP).normalized()
	if _side == 0.0:
		_side = 1.0 if along.dot(dir) >= 0.0 else -1.0
	return (along * _side - normal * 0.25).normalized()
