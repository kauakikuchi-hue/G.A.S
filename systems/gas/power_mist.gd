class_name PowerMist
extends GasPower
## Névoa: os inimigos quase não enxergam o agente e vão atrás dos outros.

## Atenção que o agente chama com a névoa (normal = 1).
@export var aggro: float = 0.05

var _before: float = 1.0


func begin(agent: AgentCube) -> void:
	_before = agent.damageable.aggro
	agent.damageable.aggro = aggro


func end(agent: AgentCube) -> void:
	agent.damageable.aggro = _before
