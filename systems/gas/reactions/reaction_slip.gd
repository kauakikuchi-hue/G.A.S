class_name ReactionSlip
extends GasReaction
## Escorregão: mutante que corre pisando no Rastro cai.

@export var down_frames: int = 90
## Abaixo desta velocidade, em m/s, ele só anda por cima.
@export var pace: float = 3.0


func laid(_agent: AgentCube, patch: GasPatch) -> void:
	patch.slip_frames = down_frames
	patch.slip_pace = pace
