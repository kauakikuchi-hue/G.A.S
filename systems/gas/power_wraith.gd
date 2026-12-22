class_name PowerWraith
extends GasPower
## Vulto: anda mais rápido, esquiva sem espera e fere quem atravessa, inclusive aliados.

@export var attack: AttackData
@export var speed: float = 1.35

var _was_dodging: bool = false
var _crossed: Array[Damageable] = []


func begin(agent: AgentCube) -> void:
	agent.speed_multiplier = speed


func tick(agent: AgentCube, _frame: int) -> void:
	agent.clear_dodge_cooldown()
	if agent.is_dodging() and not _was_dodging:
		_crossed.clear()
	_was_dodging = agent.is_dodging()
	if not _was_dodging:
		return
	for target: Damageable in targets_around(agent, attack.reach, false):
		if not _crossed.has(target):
			_crossed.append(target)
			strike(agent, target, attack)


func end(agent: AgentCube) -> void:
	agent.speed_multiplier = 1.0
