class_name ReactionStab
extends GasReaction
## Facada: o primeiro golpe de perto que sai da Névoa atordoa o alvo.

@export var stun_frames: int = 110
@export var glint_every: int = 40

var _used: bool = false


## A lâmina brilha enquanto o golpe está guardado.
func tick(agent: AgentCube, frame: int) -> void:
	if _used or frame % glint_every != 0:
		return
	var side: Vector3 = agent.facing().cross(Vector3.UP) * 0.4
	var at: Vector3 = agent.global_position + side + Vector3.UP * 0.8
	var size: Vector3 = Vector3.ONE * 0.9
	FxDrift.throw(
		agent.get_parent(), FxArt.GLINT, ReactionFx.PALE, at, agent.velocity, size, 0.35, 0.0
	)


func landed(agent: AgentCube, target: Damageable, melee: bool) -> void:
	var enemy: EnemyCube = target.body() as EnemyCube
	if _used or not melee or enemy == null:
		return
	_used = true
	enemy.stun(stun_frames)
	var world: Node = agent.get_parent()
	var at: Vector3 = enemy.middle() + Vector3.UP * 0.3
	ReactionFx.slash(world, at, Color.WHITE, 2.6)
	ReactionFx.slash(world, at + Vector3.DOWN * 0.2, ReactionFx.HOT, 3.0)
	ReactionFx.burst(world, at, ReactionFx.HOT, 2.0)
	ReactionFx.smoke(world, agent.global_position + CHEST, 7, 2.2, 0.9)
	Sfx.once(world, &"tear", -2.0)
