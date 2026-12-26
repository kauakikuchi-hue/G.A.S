class_name ReactionThorns
extends GasReaction
## Espinhos: quem bate de perto leva o dano que a Casca segurou.

@export var reach: float = 3.5
## O golpe de volta; o dano dele é o que a casca segurou.
@export var attack: AttackData


func hurt(agent: AgentCube, blow: AttackData, by: Node3D) -> void:
	var enemy: EnemyCube = by as EnemyCube
	if enemy == null or blow.is_shot or not enemy.life.can_be_hit():
		return
	var far: float = agent.global_position.distance_to(enemy.global_position)
	if far > reach + enemy.life.extra_radius:
		return
	var back: AttackData = attack.duplicate() as AttackData
	back.damage = blow.damage * (1.0 - agent.damageable.damage_multiplier)
	var world: Node = agent.get_parent()
	var chest: Vector3 = agent.global_position + CHEST
	var way: Vector3 = way_to(agent, enemy.life)
	for i: int in range(-2, 3):
		var side: Vector3 = way.rotated(Vector3.UP, i * 0.34)
		var tip: Vector3 = chest + side * (far + 0.5 - 0.35 * absi(i))
		tip.y += 0.35 - 0.12 * absi(i)
		ReactionFx.stroke(world, tip, chest, ReactionFx.HOT, 0.6, 0.6)
		ReactionFx.stroke(world, tip, chest, ReactionFx.PALE, 0.2, 0.6)
	ReactionFx.burst(world, enemy.middle(), ReactionFx.HOT, 1.5)
	GasPower.deal(agent, enemy.life, back, agent.global_position)
	Sfx.once(world, &"tear", -6.0)
