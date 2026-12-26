class_name ShopData
extends Resource
## O que a loja da run pode oferecer. Valores reais em data/shop.tres.

@export var items: Array[ShopItem] = []
@export var offers: int = 3
## Trocar a mercadoria custa isto, e mais `restock_step` a cada vez no mesmo andar.
@export var restock_price: int = 10
@export var restock_step: int = 10


## Sorteia ofertas diferentes entre as que servem agora para alguém da equipe. `seen` só volta
## quando não há novidade que baste.
func pick(
	agents: Array[AgentCube], rng: RandomNumberGenerator, seen: Array[ShopItem] = []
) -> Array[ShopItem]:
	var fresh: Array[ShopItem] = []
	var rest: Array[ShopItem] = []
	for item: ShopItem in items:
		if agents.any(item.is_useful):
			(rest if item in seen else fresh).append(item)
	var picked: Array[ShopItem] = []
	for pool: Array[ShopItem] in [fresh, rest]:
		while picked.size() < offers and not pool.is_empty():
			picked.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return picked


## Se a estante ainda tem algo útil que não está no balcão.
func has_more(agents: Array[AgentCube], shown: Array[ShopItem]) -> bool:
	return items.any(
		func(item: ShopItem) -> bool: return not item in shown and agents.any(item.is_useful)
	)


func restock_cost(times: int) -> int:
	return restock_price + restock_step * times


## Compra de verdade: só cobra se o item serve e o dinheiro dá.
static func buy(agent: AgentCube, item: ShopItem) -> bool:
	if not item.is_useful(agent) or not agent.wallet.spend(item.price):
		return false
	item.apply(agent)
	return true
