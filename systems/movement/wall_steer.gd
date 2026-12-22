class_name WallSteer
extends RefCounted
## Desvio simples de parede: escorrega sempre para o mesmo lado até o corpo inteiro ter
## caminho livre, não só o centro dele.

const WALLS: int = 1
const HEIGHT: Vector3 = Vector3(0.0, 0.5, 0.0)

var _side: float = 0.0


func steer(body: CharacterBody3D, dir: Vector3, distance: float, half_width: float) -> Vector3:
	if _is_clear(body, dir, distance, half_width):
		_side = 0.0
		return dir
	if not body.is_on_wall():
		return dir
	var normal: Vector3 = body.get_wall_normal()
	var along: Vector3 = normal.cross(Vector3.UP).normalized()
	if _side == 0.0:
		_side = 1.0 if along.dot(dir) >= 0.0 else -1.0
	return (along * _side - normal * 0.25).normalized()


func _is_clear(body: CharacterBody3D, dir: Vector3, distance: float, half_width: float) -> bool:
	var space: PhysicsDirectSpaceState3D = body.get_world_3d().direct_space_state
	var side: Vector3 = dir.cross(Vector3.UP) * half_width
	# Raios mais juntos que a parede mais fina: senão, a ponta dela passa entre dois.
	for offset: Vector3 in [Vector3.ZERO, side, -side, side * 0.5, side * -0.5]:
		var from: Vector3 = body.global_position + HEIGHT + offset
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from, from + dir * distance, WALLS
		)
		ray.hit_from_inside = true
		if not space.intersect_ray(ray).is_empty():
			return false
	return true
