class_name ShopData
extends Resource
## O que a loja da run pode oferecer. Valores reais em data/shop.tres.

@export var items: Array[ShopItem] = []
@export var offers: int = 3
## Quadros parado em cima para comprar (passar correndo não compra).
@export var buy_frames: int = 24


## Sorteia ofertas diferentes entre as que servem agora para alguém da equipe.
func pick(agents: Array[AgentCube], rng: RandomNumberGenerator) -> Array[ShopItem]:
	var pool: Array[ShopItem] = []
	for item: ShopItem in items:
		if agents.any(item.is_useful):
			pool.append(item)
	var picked: Array[ShopItem] = []
	while picked.size() < offers and not pool.is_empty():
		picked.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return picked


## Compra de verdade: só cobra se o item serve e o dinheiro dá.
static func buy(agent: AgentCube, item: ShopItem) -> bool:
	if not item.is_useful(agent) or not agent.wallet.spend(item.price):
		return false
	item.apply(agent)
	return true
