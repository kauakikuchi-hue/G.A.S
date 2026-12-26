class_name ReactionHumanShield
extends GasReaction
## Escudo de gente: o tiro inimigo acerta quem foi puxado, mutante ou colega, não o agente.

## Quem foi puxado serve de escudo por estes quadros, a até esta distância.
@export var hold_frames: int = 130
@export var radius: float = 5.0

## Número de instância de cada puxado e até quando ele serve.
var _pulled: Dictionary[int, int] = {}


func struck(_agent: AgentCube, target: Damageable) -> void:
	_pulled[target.get_instance_id()] = SimClock.now() + hold_frames


func swallows(agent: AgentCube, attack: AttackData, direction: Vector3, by: Node3D) -> bool:
	if not attack.is_shot or not by is EnemyCube:
		return false
	var body: Damageable = _nearest(agent, by)
	if body == null:
		return false
	var world: Node = agent.get_parent()
	var front: Vector3 = agent.global_position - direction * (0.9 + body.extra_radius)
	var spot: Vector3 = body.body().global_position + CHEST
	ReactionFx.stroke(world, agent.global_position + CHEST, spot, ReactionFx.HOT, 0.6, 0.5)
	# Puxado para a frente do agente na hora do tiro.
	var puppet: CharacterBody3D = body.body() as CharacterBody3D
	if puppet:
		puppet.velocity = (front - puppet.global_position) * 7.0
	body.take_hit(attack, direction, spot, 1.0, agent)
	HitSpark.spawn(world, spot, EnemyCube.SPARK_COLOR, 1.4, direction)
	ReactionFx.burst(world, spot, ReactionFx.HOT, 1.7)
	Sfx.once(world, &"block", -4.0)
	return true


## Quem já tem o próprio desvio não serve: um jogaria o tiro no outro sem fim.
func _nearest(agent: AgentCube, shooter: Node3D) -> Damageable:
	var best: Damageable = null
	var best_dist: float = radius
	for id: int in _pulled.keys():
		if not is_instance_id_valid(id) or _pulled[id] < SimClock.now():
			_pulled.erase(id)
			continue
		var life: Damageable = instance_from_id(id) as Damageable
		if not life.can_be_hit() or life.ward.is_valid() or life.body() == shooter:
			continue
		var dist: float = life.body().global_position.distance_to(agent.global_position)
		if dist <= best_dist:
			best = life
			best_dist = dist
	return best
