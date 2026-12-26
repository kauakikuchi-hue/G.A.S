class_name ReactionPile
extends GasReaction
## Amontoado: quem o Arrasto puxa chega amarrado e fica atordoado.

@export var stun_frames: int = 80


func struck(agent: AgentCube, target: Damageable) -> void:
	var enemy: EnemyCube = target.body() as EnemyCube
	var mate: AgentCube = target.body() as AgentCube
	if enemy:
		# O atordoamento para o corpo; o puxão tem de continuar.
		var pull: Vector3 = enemy.velocity
		enemy.stun(stun_frames)
		enemy.velocity = pull
	elif mate:
		mate.bind.slow(stun_frames)
	if not target.is_alive():
		return
	var world: Node = agent.get_parent()
	var spot: Vector3 = target.body().global_position + CHEST
	ReactionFx.stroke(world, agent.global_position + CHEST, spot, ReactionFx.PALE, 0.3, 0.5)
	ReactionFx.rope(target.body(), spot, 0.5 + target.extra_radius)
	Sfx.once(world, &"base_shove", -12.0)
