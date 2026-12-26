class_name GearShelf
extends RefCounted
## O equipamento que o barman do clube separou para vender. Muda a cada missão, ou por dinheiro.

## O que está no balcão; vazio = ainda não separou.
static var ids: Array[StringName] = []


## O que está à venda até a próxima missão.
static func on_sale(offers: int) -> Array[StringName]:
	if ids.is_empty():
		restock(offers)
	return ids


## Outro sorteio, só com o que a equipe não tem; o que já estava à venda fica por último.
static func restock(offers: int) -> void:
	var rng: RandomNumberGenerator = SimClock.dice()
	var fresh: Array[StringName] = []
	var seen: Array[StringName] = []
	for gear: GearData in GearData.load_all():
		if not Session.owns(gear.id):
			(seen if gear.id in ids else fresh).append(gear.id)
	ids = []
	for pool: Array[StringName] in [fresh, seen]:
		while ids.size() < offers and not pool.is_empty():
			ids.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))


## Se o barman ainda tem algo que não é da equipe nem está à venda.
static func has_more() -> bool:
	return GearData.load_all().any(
		func(gear: GearData) -> bool: return not Session.owns(gear.id) and not gear.id in ids
	)
