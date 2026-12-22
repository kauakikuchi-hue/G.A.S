class_name PowerPulse
extends GasPower
## Pulso: ondas de choque que empurram e atordoam tudo em volta, inclusive aliados.

@export var attack: AttackData
@export var interval_frames: int = 50


func tick(agent: AgentCube, frame: int) -> void:
	if frame % interval_frames != 0:
		return
	GasFx.ring(agent.get_parent(), agent.global_position, attack.reach)
	if agent.get_camera():
		agent.get_camera().add_trauma(attack.shake_trauma, Vector3.ZERO)
	for target: Damageable in targets_around(agent, attack.reach, false):
		strike(agent, target, attack)
