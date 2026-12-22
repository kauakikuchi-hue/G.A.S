class_name PowerDrag
extends GasPower
## Arrasto: puxa tudo em volta para perto do agente, inclusive aliados.

## O empurrão do golpe é negativo: puxa em vez de afastar.
@export var attack: AttackData
@export var interval_frames: int = 70


func tick(agent: AgentCube, frame: int) -> void:
	if frame % interval_frames != 0:
		return
	GasFx.implosion(agent.get_parent(), agent.global_position, attack.reach)
	for target: Damageable in targets_around(agent, attack.reach, false):
		strike(agent, target, attack)
