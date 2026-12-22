class_name SkillActions
extends RefCounted
## Habilidades ativas do 3 (suprimento e sobrecarga) e do 4 (granada).

const SUPPLY_RADIUS: float = 5.0
const SHOCK_RANGE: float = 10.0
const SHOCK_RADIUS: float = 3.5
const THROW_RANGE: float = 8.0
const TECH: Color = Color(0.55, 0.85, 1.0, 0.8)


## Vida e reserva cheia para quem está perto.
static func supply(agent: AgentCube, team: Array[AgentCube], health: float) -> void:
	GasFx.ring(agent.get_parent(), agent.global_position, SUPPLY_RADIUS, TECH)
	for other: AgentCube in team:
		if agent.global_position.distance_to(other.global_position) <= SUPPLY_RADIUS:
			other.damageable.heal(health)
			other.shot.refill_reserve()


## Atordoa o inimigo mirado e os que estão em volta. Falso se não há alvo.
static func shock(agent: AgentCube, frames: int) -> bool:
	var target: Node3D = aimed(agent, SHOCK_RANGE)
	if target == null:
		return false
	var up: Vector3 = Vector3.UP * 0.6
	GasFx.bolt(agent.get_parent(), agent.global_position + up, target.global_position + up, TECH)
	GasFx.ring(agent.get_parent(), target.global_position, SHOCK_RADIUS, TECH)
	for node: Node in agent.get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or not (node as Damageable).is_alive():
			continue
		if enemy.global_position.distance_to(target.global_position) <= SHOCK_RADIUS:
			enemy.stun(frames)
	return true


## Joga a granada no inimigo mirado; sem inimigo, à frente.
static func throw_grenade(agent: AgentCube, damage: float) -> void:
	var target: Node3D = aimed(agent, THROW_RANGE)
	var dir: Vector3 = (agent.get_node("Aim") as AgentAim).direction()
	var spot: Vector3 = agent.global_position + dir * THROW_RANGE * 0.6
	if target:
		spot = target.global_position
	Grenade.throw(agent, Vector3(spot.x, 0.0, spot.z), damage)


## O inimigo mais perto da direção da mira, dentro do alcance e à vista.
static func aimed(agent: AgentCube, reach: float) -> Node3D:
	var aim: AgentAim = agent.get_node("Aim")
	var dir: Vector3 = aim.direction()
	var best: Node3D = null
	var best_score: float = INF
	for node: Node in agent.get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: Damageable = node as Damageable
		if enemy == null or enemy.team != Damageable.Team.ENEMY or not enemy.is_alive():
			continue
		var to: Vector3 = enemy.body().global_position - agent.global_position
		to.y = 0.0
		if to.length() > reach or not aim.can_see(enemy.body()):
			continue
		var score: float = dir.angle_to(to) * 5.0 + to.length() * 0.3
		if score < best_score:
			best = enemy.body()
			best_score = score
	return best
