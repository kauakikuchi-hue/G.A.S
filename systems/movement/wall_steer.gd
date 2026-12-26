class_name WallSteer
extends RefCounted
## Desvio simples de parede: escorrega sempre para o mesmo lado até o corpo inteiro ter
## caminho livre, não só o centro dele. Num mapa com caminhos (PathGrid), segue o caminho.

const WALLS: int = 1
const HEIGHT: Vector3 = Vector3(0.0, 0.5, 0.0)
## Quadros até refazer o caminho, mesmo com o destino parado.
const REPATH: int = 150
const GOAL_SLACK: float = 1.0
const LOOK_AHEAD: int = 8
const LOOK_EVERY: int = 6

## Círculo no chão que este corpo contorna; raio zero, nenhum.
var danger: Vector3 = Vector3.ZERO
var danger_radius: float = 0.0

var _side: float = 0.0
var _way: PackedVector3Array = PackedVector3Array()
var _goal: Vector3 = Vector3.INF
var _look_at: int = 0
var _repath_at: int = 0


func steer(body: CharacterBody3D, dir: Vector3, distance: float, half_width: float) -> Vector3:
	if _is_clear(body, dir, distance, half_width):
		_side = 0.0
		_way.clear()
		return dir
	if PathGrid.current:
		return _follow_way(body, body.global_position + dir * distance, half_width)
	if not body.is_on_wall():
		return dir
	var normal: Vector3 = body.get_wall_normal()
	var along: Vector3 = normal.cross(Vector3.UP).normalized()
	if _side == 0.0:
		_side = 1.0 if along.dot(dir) >= 0.0 else -1.0
	return (along * _side - normal * 0.25).normalized()


## Para fora do perigo: em linha reta, ou, se há móvel ou parede na frente, pelo chão livre. Quem só
## fugisse em linha reta ficaria empurrando a quina.
func leave(body: CharacterBody3D, half_width: float) -> Vector3:
	var here: Vector3 = body.global_position
	var out: Vector3 = Vector3(here.x - danger.x, 0.0, here.z - danger.z)
	var away: float = out.length()
	out = out / away if away > 0.05 else Vector3.RIGHT
	var left: float = danger_radius - away + half_width
	if PathGrid.current == null or _is_clear(body, out, left, half_width):
		return out
	var next: Vector3 = PathGrid.current.way_out(here, danger, danger_radius)
	if not next.is_finite():
		return out
	return Vector3(next.x - here.x, 0.0, next.z - here.z).normalized()


## Segue o caminho guardado, sempre para o ponto mais longe que dá para alcançar em linha
## reta. Só refaz quando o destino muda, senão dois caminhos iguais fazem ir e voltar.
func _follow_way(body: CharacterBody3D, goal: Vector3, half_width: float) -> Vector3:
	var here: Vector3 = body.global_position
	var now: int = SimClock.now()
	if _way.is_empty() or now >= _repath_at or _goal.distance_to(goal) > GOAL_SLACK:
		_way.clear()
		if half_width > PathGrid.WIDE:
			_way = PathGrid.current.wide_way(here, goal)
		if _way.is_empty():
			_way = PathGrid.current.way(here, goal, danger, danger_radius)
		_goal = goal
		_repath_at = now + REPATH
		_look_at = 0
	if _way.is_empty():
		return Vector3(goal.x - here.x, 0.0, goal.z - here.z).normalized()
	if now >= _look_at:
		_look_at = now + LOOK_EVERY
		for i: int in range(mini(LOOK_AHEAD, _way.size()) - 1, 0, -1):
			var to: Vector3 = _way[i] - here
			to.y = 0.0
			if _is_clear(body, to.normalized(), to.length(), half_width):
				_way = _way.slice(i)
				break
	var step: Vector3 = _way[0] - here
	step.y = 0.0
	if step.length() < 0.3 and _way.size() > 1:
		_way = _way.slice(1)
		step = _way[0] - here
		step.y = 0.0
	return step.normalized()


func _is_clear(body: CharacterBody3D, dir: Vector3, distance: float, half_width: float) -> bool:
	if _crosses_danger(body.global_position, dir, distance):
		return false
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


## Se a linha reta entra no perigo. Quem já está dentro sai por conta própria.
func _crosses_danger(here: Vector3, dir: Vector3, distance: float) -> bool:
	if danger_radius <= 0.0 or PathGrid.current == null:
		return false
	var to: Vector3 = Vector3(danger.x - here.x, 0.0, danger.z - here.z)
	if to.length() <= danger_radius:
		return dir.dot(to) > 0.0
	var along: float = clampf(to.dot(dir), 0.0, distance)
	return (to - dir * along).length() < danger_radius
