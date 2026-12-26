class_name BarrelSpot
extends InteractSpot
## O botão do tonel. Nas costas de alguém, só essa pessoa o usa, e para soltar.

var barrel: GasBarrel


func serves(agent: AgentCube) -> bool:
	if barrel.carrier:
		return enabled and agent == barrel.carrier
	return super(agent) and not agent.is_busy()
