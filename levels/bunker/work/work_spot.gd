class_name WorkSpot
extends InteractSpot
## O botão de um objeto de trabalho: só aparece para quem sabe fazer e ainda não está nele.

var station: Station


func serves(agent: AgentCube) -> bool:
	return super(agent) and station.can_start(agent)


func light(on: bool) -> void:
	super(on)
	station.plate.set_shown(not on and station.is_open())
