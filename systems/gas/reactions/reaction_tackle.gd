class_name ReactionTackle
extends GasReaction
## Encontrão: esquivar com a Casca derruba quem está no caminho, colega também.

@export var attack: AttackData
@export var down_frames: int = 100

var _hit: Array[Damageable] = []


func dodge_began(agent: AgentCube) -> void:
	_hit.clear()
	ReactionFx.smoke(agent.get_parent(), agent.global_position + CHEST * 0.5, 5, 1.6, 0.8)


## Uma bola de casca que rola: fumaça e riscos em volta do corpo.
func dodging(agent: AgentCube) -> void:
	var world: Node = agent.get_parent()
	var at: Vector3 = agent.global_position + CHEST
	var side: Vector3 = agent.facing().cross(Vector3.UP)
	for half: float in [-0.55, 0.55]:
		var edge: Vector3 = at + side * half
		ReactionFx.stroke(
			world,
			edge + agent.facing() * 0.8,
			edge - agent.facing() * 0.9,
			ReactionFx.HOT,
			0.4,
			0.3
		)
	FxDrift.throw(world, FxArt.PUFF, ReactionFx.SMOKE, at, Vector3.UP, Vector3.ONE * 1.1, 0.4)
	for target: Damageable in GasPower.targets_around(agent, attack.reach, false):
		if _hit.has(target):
			continue
		_hit.append(target)
		var way: Vector3 = way_to(agent, target)
		GasPower.deal(agent, target, attack, agent.global_position)
		knock_down(target, way, down_frames)
		var spot: Vector3 = target.body().global_position + CHEST
		ReactionFx.burst(world, spot, ReactionFx.HOT, 2.2)
		ReactionFx.smoke(world, spot, 6, 3.0, 0.7)
		Sfx.once(world, &"base_punch", 0.0)
