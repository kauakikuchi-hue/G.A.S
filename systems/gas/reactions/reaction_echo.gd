class_name ReactionEcho
extends GasReaction
## Eco: cada onda do Pulso se repete no mesmo lugar meio segundo depois.

@export var attack: AttackData
@export var delay_frames: int = 30

var _frame: int = 0
## Quadro em que cada onda volta, e onde.
var _due: Dictionary[int, Vector3] = {}


func waved(agent: AgentCube, center: Vector3) -> void:
	_due[_frame + delay_frames] = center
	# A marca de onde ela vai voltar: a fumaça se junta de fora para dentro.
	for i: int in 8:
		var out: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / 8.0) * attack.reach * 0.7
		var from: Vector3 = center + out + Vector3.UP * 0.25
		var pace: Vector3 = -out / (delay_frames / 60.0)
		var size: Vector3 = Vector3.ONE * 0.7
		FxDrift.throw(agent.get_parent(), FxArt.PUFF, ReactionFx.SMOKE, from, pace, size, 0.55, 0.0)


func tick(agent: AgentCube, frame: int) -> void:
	_frame = frame
	if not _due.has(frame):
		return
	var center: Vector3 = _due[frame]
	_due.erase(frame)
	PowerPulse.burst(agent, center, attack, ReactionFx.PALE)
	ReactionFx.burst(agent.get_parent(), center + CHEST * 0.5, ReactionFx.PALE, attack.reach * 0.7)
	ReactionFx.smoke(agent.get_parent(), center + CHEST * 0.4, 8, attack.reach * 2.0, 0.9)
	Sfx.once(agent.get_parent(), &"slam", -10.0)
