class_name AttackMath
extends RefCounted
## Contas de alcance do golpe no chão (ignora a altura).


static func in_arc(
	origin: Vector3, facing: Vector3, target: Vector3, reach: float, arc_deg: float
) -> bool:
	var to_target: Vector3 = target - origin
	to_target.y = 0.0
	var flat_facing: Vector3 = Vector3(facing.x, 0.0, facing.z)
	if to_target.length() > reach:
		return false
	if to_target.length() < 0.001 or arc_deg >= 360.0:
		return true
	if flat_facing.length() < 0.001:
		return false
	var angle: float = rad_to_deg(flat_facing.angle_to(to_target))
	return angle <= arc_deg * 0.5


## Se o alvo está na faixa que sai de `origin` na direção `dir`.
static func in_lane(
	origin: Vector3, dir: Vector3, target: Vector3, length: float, width: float
) -> bool:
	var to: Vector3 = target - origin
	to.y = 0.0
	var along: float = to.dot(dir)
	var side: float = (to - dir * along).length()
	return along >= 0.0 and along <= length and side <= width * 0.5
