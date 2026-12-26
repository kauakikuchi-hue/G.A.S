class_name PowerTrail
extends GasPower
## Rastro: o caminho andado fica coberto de gás que fere quem pisa, inclusive aliados.

@export var attack: AttackData
## Distância andada entre uma mancha e outra.
@export var spacing: float = 1.0
@export var patch_frames: int = 180
## Quadros entre um dano e outro para quem fica em cima.
@export var bite_frames: int = 30

var _last: Vector3 = Vector3.INF


func tick(agent: AgentCube, _frame: int) -> void:
	var here: Vector3 = agent.global_position
	if _last.is_finite() and _last.distance_to(here) < spacing:
		return
	_last = here
	var patch: GasPatch = GasPatch.new()
	patch.setup(agent, attack, patch_frames, bite_frames)
	agent.gas.laid(patch)
	agent.get_parent().add_child(patch)
	patch.global_position = here
