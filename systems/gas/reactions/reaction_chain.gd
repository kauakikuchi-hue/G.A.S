class_name ReactionChain
extends GasReaction
## Corrente: o raio da Descarga salta do primeiro alvo para os inimigos perto dele.

@export var attack: AttackData
@export var jumps: int = 2
## Até onde ele salta de um corpo ao outro.
@export var radius: float = 4.5


func struck(agent: AgentCube, target: Damageable) -> void:
	var hit: Array[Damageable] = [target]
	var world: Node = agent.get_parent()
	for i: int in jumps:
		var last: Vector3 = hit.back().body().global_position
		var next: Damageable = _next(agent, last, hit)
		if next == null:
			break
		hit.append(next)
		ReactionFx.zap(world, last + CHEST, next.body().global_position + CHEST)
		GasPower.deal(agent, next, attack, last)
	if hit.size() > 1:
		Sfx.once(world, &"laser", -16.0)


func _next(agent: AgentCube, from: Vector3, hit: Array[Damageable]) -> Damageable:
	for other: Damageable in GasPower.targets_around(agent, radius, true, from):
		if not hit.has(other):
			return other
	return null
