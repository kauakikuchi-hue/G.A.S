class_name ShopItem
extends Resource
## Um item da loja da run. Valores reais em data/item_*.tres.

enum Kind { AMMO, HEAL, FAST_RELOAD, GAS_USE, ANTIDOTE, BOOST }

@export var display_name: String = ""
## O que faz, em uma linha. {n} vira `amount` e {pct}, ele em porcentagem.
@export var effect: String = ""
@export var kind: Kind = Kind.HEAL
@export var price: int = 10
## Vida curada, fração do tempo de recarga, da vida máxima devolvida ou tamanho do reforço.
@export var amount: float = 0.0
## No reforço, o atributo que cresce até o fim da missão.
@export var boost: StringName = &""
## O modelo em cima do balcão (levels/lobby/props/goods).
@export var prop: StringName = &"medkit"


func effect_text() -> String:
	return effect.format({"n": roundi(amount), "pct": "%d%%" % roundi(amount * 100.0)})


## Se comprar agora muda alguma coisa. A loja não oferece nem vende o que não muda.
func is_useful(agent: AgentCube) -> bool:
	var dmg: Damageable = agent.damageable
	var useful: bool = false
	match kind:
		Kind.AMMO:
			useful = agent.shot.needs_ammo()
		Kind.HEAL:
			useful = dmg.health < dmg.max_health
		Kind.FAST_RELOAD:
			useful = agent.shot.reload_time >= 1.0
		Kind.GAS_USE:
			useful = agent.gas.state.can_add_use()
		Kind.ANTIDOTE:
			useful = agent.gas.state.max_fraction < 0.999 or agent.gas.state.disease != null
		Kind.BOOST:
			useful = not agent.skills.boosts.has(boost)
	return useful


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
		Kind.BOOST:
			agent.skills.add_boost(boost, amount)
