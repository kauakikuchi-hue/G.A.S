class_name PowerMist
extends GasPower
## Névoa: os inimigos quase não enxergam o agente e vão atrás dos outros.

## Parte da atenção que sobra com a névoa (normal = 1).
@export var aggro: float = 0.05


func begin(agent: AgentCube) -> void:
	agent.damageable.veil = aggro


func end(agent: AgentCube) -> void:
	agent.damageable.veil = 1.0
