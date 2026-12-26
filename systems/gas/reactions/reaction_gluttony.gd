class_name ReactionGluttony
extends GasReaction
## Gula: com a vida cheia, o que sobra da Sangria devolve a vida máxima que o gás levou.

## Parte da vida máxima original que cada uso pode devolver.
@export var limit: float = 0.05

var _given: float = 0.0


func healed(agent: AgentCube, _amount: float, spare: float) -> void:
	var life: Damageable = agent.damageable
	var state: GasState = agent.gas.state
	var bite: float = minf(spare / life.base_max, minf(limit - _given, 1.0 - state.max_fraction))
	if bite <= 0.0001:
		return
	_given += bite
	state.restore(bite)
	life.set_max_fraction(state.max_fraction)
	life.heal(bite * life.base_max)
	var world: Node = agent.get_parent()
	ReactionFx.rise(world, agent.global_position, GasFx.TECH, 8)
	ReactionFx.burst(world, agent.global_position + CHEST, GasFx.TECH, 1.7)
	Sfx.once(world, &"base_gulp", -3.0)
