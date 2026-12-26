class_name PowerPulse
extends GasPower
## Pulso: ondas de choque que empurram e atordoam tudo em volta, inclusive aliados.

@export var attack: AttackData
@export var interval_frames: int = 50


func tick(agent: AgentCube, frame: int) -> void:
	if frame % interval_frames != 0:
		return
	burst(agent, agent.global_position, attack)
	agent.gas.waved(agent.global_position)


## Uma onda a partir de `center`.
static func burst(
	agent: AgentCube, center: Vector3, attack: AttackData, color: Color = GasFx.COLOR
) -> void:
	GasFx.ring(agent.get_parent(), center, attack.reach, color)
	if agent.get_camera():
		agent.get_camera().add_trauma(attack.shake_trauma, Vector3.ZERO)
	for target: Damageable in targets_around(agent, attack.reach, false, center):
		deal(agent, target, attack, center)
