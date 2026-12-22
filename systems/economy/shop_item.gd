class_name ShopItem
extends Resource
## Um item da loja da run. Valores reais em data/item_*.tres.

enum Kind { AMMO, HEAL, FAST_RELOAD, GAS_USE, ANTIDOTE }

@export var display_name: String = ""
@export var kind: Kind = Kind.HEAL
@export var price: int = 10
## Vida curada, fração do tempo de recarga ou fração da vida máxima devolvida.
@export var amount: float = 0.0


## Se comprar agora muda alguma coisa. A loja não oferece nem vende o que não muda.
func is_useful(agent: AgentCube) -> bool:
	var dmg: Damageable = agent.damageable
	match kind:
		Kind.AMMO:
			return agent.shot.needs_ammo()
		Kind.HEAL:
			return dmg.health < dmg.max_health
		Kind.FAST_RELOAD:
			return agent.shot.reload_time >= 1.0
		Kind.GAS_USE:
			return agent.gas.state.can_add_use()
		Kind.ANTIDOTE:
			return agent.gas.state.max_fraction < 0.999 or agent.gas.state.disease != null
	return false


func apply(agent: AgentCube) -> void:
	match kind:
		Kind.AMMO:
			agent.shot.refill_reserve()
		Kind.HEAL:
			agent.damageable.heal(amount)
		Kind.FAST_RELOAD:
			agent.shot.set_reload_time(amount)
		Kind.GAS_USE:
			agent.gas.state.add_use()
		Kind.ANTIDOTE:
			agent.gas.restore_max(amount)
