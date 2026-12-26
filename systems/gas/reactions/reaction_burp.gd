class_name ReactionBurp
extends GasReaction
## Arroto: quando o poder acaba, a onda derruba quem está em volta, aliado também.

@export var radius: float = 3.6
@export var down_frames: int = 100
@export var push: float = 7.0


func ended(agent: AgentCube, cut: bool) -> void:
	if cut:
		return
	var world: Node = agent.get_parent()
	var mouth: Vector3 = agent.global_position + CHEST
	for target: Damageable in GasPower.targets_around(agent, radius, false):
		var way: Vector3 = way_to(agent, target)
		var mate: AgentCube = target.body() as AgentCube
		if mate:
			mate.velocity += way * push
		knock_down(target, way, down_frames)
	ReactionFx.burst(world, mouth, ReactionFx.HOT, radius * 1.1)
	ReactionFx.smoke(world, mouth, 12, radius * 3.0, 1.5, 0.8)
	ReactionFx.smoke(world, mouth, 6, radius * 1.4, 1.1, 0.9)
	Sfx.once(world, &"base_burp", 2.0)
	if agent.get_camera():
		agent.get_camera().add_trauma(0.45, Vector3.ZERO)
