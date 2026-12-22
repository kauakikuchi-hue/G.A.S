class_name PowerShell
extends GasPower
## Casca: a pele endurece e quase todo o dano é ignorado.

@export var damage_taken: float = 0.15


func begin(agent: AgentCube) -> void:
	agent.damageable().damage_multiplier = damage_taken


func end(agent: AgentCube) -> void:
	agent.damageable().damage_multiplier = 1.0
