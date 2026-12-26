class_name ReactionTransfusion
extends GasReaction
## Transfusão: a vida que a Sangria tira também vai para o aliado mais ferido por perto.

@export var radius: float = 7.0


func healed(agent: AgentCube, amount: float, _spare: float) -> void:
	var worst: AgentCube = null
	var lowest: float = 0.999
	for mate: AgentCube in mates_near(agent, radius):
		var part: float = mate.damageable.health / mate.damageable.max_health
		if part < lowest:
			lowest = part
			worst = mate
	if worst == null:
		return
	worst.damageable.heal(amount)
	var world: Node = agent.get_parent()
	var from: Vector3 = agent.global_position + CHEST
	var to: Vector3 = worst.global_position + CHEST
	# A mangueira pende no meio.
	var middle: Vector3 = (from + to) * 0.5 + Vector3.DOWN * 0.35
	ReactionFx.stroke(world, middle, from, GasFx.TECH, 0.45, 0.45)
	ReactionFx.stroke(world, to, middle, GasFx.TECH, 0.45, 0.45)
	ReactionFx.rise(world, worst.global_position, GasFx.TECH, 4)
	Sfx.once(world, &"heal", -18.0)
