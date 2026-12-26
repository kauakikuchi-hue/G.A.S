class_name ReactionRod
extends GasReaction
## Para-raios: quem bate no agente leva um raio de volta, de perto ou de longe.

@export var attack: AttackData


func hurt(agent: AgentCube, _attack: AttackData, by: Node3D) -> void:
	var enemy: EnemyCube = by as EnemyCube
	if enemy == null or not enemy.life.can_be_hit():
		return
	var world: Node = agent.get_parent()
	var head: Vector3 = agent.global_position + Vector3.UP * 1.4
	ReactionFx.sky(world, head)
	ReactionFx.zap(world, head, enemy.middle(), ReactionFx.PALE, 0.7)
	GasPower.deal(agent, enemy.life, attack, agent.global_position)
	Sfx.once(world, &"laser", -6.0)
	Sfx.once(world, &"heavy", -8.0)
