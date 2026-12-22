class_name PowerDischarge
extends GasPower
## Descarga: raios saltam sozinhos no inimigo mais perto enquanto o agente faz outra coisa.

@export var attack: AttackData
@export var interval_frames: int = 18


func tick(agent: AgentCube, frame: int) -> void:
	if frame % interval_frames != 0:
		return
	var targets: Array[Damageable] = targets_around(agent, attack.reach, true)
	if targets.is_empty():
		return
	var up: Vector3 = Vector3.UP * 0.5
	var to: Vector3 = targets[0].body().global_position + up
	GasFx.bolt(agent.get_parent(), agent.global_position + up, to)
	strike(agent, targets[0], attack)
