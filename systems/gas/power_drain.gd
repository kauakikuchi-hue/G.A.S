class_name PowerDrain
extends GasPower
## Sangria: suga a vida dos inimigos colados no agente.

@export var attack: AttackData
@export var interval_frames: int = 30
@export var max_targets: int = 3
## Vida devolvida por inimigo sugado.
@export var heal_per_target: float = 4.0


func tick(agent: AgentCube, frame: int) -> void:
	if frame % interval_frames != 0:
		return
	var up: Vector3 = Vector3.UP * 0.5
	var amount: float = 0.0
	for target: Damageable in targets_around(agent, attack.reach, true).slice(0, max_targets):
		var from: Vector3 = target.body().global_position + up
		GasFx.bolt(agent.get_parent(), from, agent.global_position + up)
		strike(agent, target, attack)
		amount += heal_per_target
	if amount > 0.0:
		var before: float = agent.damageable.health
		agent.damageable.heal(amount)
		agent.gas.healed(amount, amount - (agent.damageable.health - before))
