class_name ReactionCraving
extends GasReaction
## Vício: o corpo puxa o que resta de cada mutante morto por perto e o poder dura mais.

@export var radius: float = 6.0
@export var gain_frames: int = 60
## Até quantas vezes o tempo normal.
@export var limit: float = 2.0

## Os que já morreram ou já renderam, por número de instância.
var _spent: Array[int] = []
var _most: int = 0


func began(agent: AgentCube) -> void:
	_most = int(agent.gas.duration() * limit)
	for enemy: EnemyCube in _dead(agent):
		_spent.append(enemy.get_instance_id())


func tick(agent: AgentCube, _frame: int) -> void:
	for enemy: EnemyCube in _dead(agent):
		if _spent.has(enemy.get_instance_id()):
			continue
		_spent.append(enemy.get_instance_id())
		if agent.global_position.distance_to(enemy.global_position) > radius:
			continue
		agent.gas.extend(mini(gain_frames, _most - agent.gas.duration()))
		var world: Node = agent.get_parent()
		var to: Vector3 = agent.global_position + CHEST
		ReactionFx.breath(world, enemy.global_position + CHEST * 0.5, to, 10, ReactionFx.HOT)
		ReactionFx.rise(world, agent.global_position, ReactionFx.PALE, 5)
		Sfx.once(world, &"base_gulp", -2.0)


func _dead(agent: AgentCube) -> Array[EnemyCube]:
	var found: Array[EnemyCube] = []
	for node: Node in agent.get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy and not enemy.is_alive() and not enemy.life.is_fallen():
			found.append(enemy)
	return found
