class_name ReactionContagion
extends GasReaction
## Contágio: ao inalar, sopra o mesmo poder no aliado de pé mais perto, de graça.

@export var radius: float = 5.0
## Parte do tempo normal do poder que o aliado recebe.
@export var share: float = 0.5


func inhaled(agent: AgentCube, source: GasPower) -> void:
	for mate: AgentCube in mates_near(agent, radius):
		if not mate.gas.receive(source, int(source.duration_frames * share)):
			continue
		var from: Vector3 = agent.global_position + CHEST
		var to: Vector3 = mate.global_position + CHEST
		var world: Node = agent.get_parent()
		ReactionFx.stroke(world, to, from, ReactionFx.HOT, 1.1, 0.8)
		ReactionFx.breath(world, from, to, 14, ReactionFx.HOT, 0.9)
		ReactionFx.smoke(agent.get_parent(), mate.global_position + CHEST, 7, 1.8, 0.9)
		Sfx.once(agent.get_parent(), &"base_steam", -8.0)
		return
