class_name ReactionDecoy
extends GasReaction
## Sósia: a Névoa deixa no lugar uma nuvem com a forma do agente, e os inimigos vão nela.

## Quanto a nuvem chama atenção (agente = 1), e até onde tira o mutante de um aliado.
@export var aggro: float = 8.0
@export var radius: float = 9.0

var _decoy: GasDecoy


func began(agent: AgentCube) -> void:
	_decoy = GasDecoy.leave(agent, aggro, radius)
	ReactionFx.smoke(agent.get_parent(), agent.global_position + CHEST, 9, 2.4, 1.0)
	Sfx.once(agent.get_parent(), &"base_steam", -6.0)


func ended(_agent: AgentCube, _cut: bool) -> void:
	if is_instance_valid(_decoy):
		_decoy.fade()
