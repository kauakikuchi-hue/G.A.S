class_name ReactionFuse
extends GasReaction
## Pavio: tiro ou granada que cai no Rastro acende ele inteiro, e o fogo corre explodindo.

@export var attack: AttackData
## Metros que o fogo corre por quadro.
@export var pace: float = 0.25


func laid(_agent: AgentCube, patch: GasPatch) -> void:
	patch.fuse = attack
	patch.fuse_pace = pace
