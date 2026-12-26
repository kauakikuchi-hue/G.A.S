class_name FinisherShelf
extends RefCounted
## Finalizações no balcão do barman: só aparência, por isso custam mais que equipamento. O tiro que
## todo agente traz só aparece quando há outra para trocar. A compra é da equipe; cada número usa a
## sua.

static var _bought: Array[StringName] = []
static var _used: Dictionary[int, StringName] = {}


static func owns(id: StringName) -> bool:
	return id == FinisherData.FIRST or _bought.has(id)


## A finalização deste número.
static func of(number: int) -> FinisherData:
	return FinisherData.find(_used.get(number, FinisherData.FIRST))


## Para o arquivo da run.
static func pack() -> Dictionary:
	var used: Dictionary = {}
	for number: int in _used:
		used[str(number)] = String(_used[number])
	return {"bought": _bought.map(func(id: StringName) -> String: return id), "used": used}


## Lê do arquivo só o que existe e a equipe tem; vazio limpa tudo.
static func read(raw: Variant) -> void:
	_bought = []
	_used = {}
	var data: Dictionary = raw if raw is Dictionary else {}
	for id: Variant in data["bought"] if data.get("bought") is Array else []:
		var key: StringName = StringName(str(id))
		if FinisherData.find(key) and not owns(key):
			_bought.append(key)
	var used: Dictionary = data["used"] if data.get("used") is Dictionary else {}
	for number: int in range(1, 6):
		var key: StringName = StringName(str(used.get(str(number), "")))
		if owns(key):
			_used[number] = key


static func on_sale() -> Array[FinisherData]:
	var all: Array[FinisherData] = FinisherData.load_all()
	var bought: bool = all.any(
		func(one: FinisherData) -> bool: return one.price > 0 and owns(one.id)
	)
	return all.filter(func(one: FinisherData) -> bool: return one.price > 0 or bought)


static func rows(agent: AgentCube) -> Array[ShopRow]:
	var found: Array[ShopRow] = []
	for one: FinisherData in on_sale():
		var used: bool = agent.finish.finisher == one
		var owned: bool = owns(one.id)
		var state: String = "$ %d" % one.price
		if used:
			state = "com o %d" % agent.number()
		elif owned:
			state = "usar"
		var pays: bool = owned or agent.wallet.money >= one.price
		var row: ShopRow = ShopRow.make(one.display_name, one.effect, state, not used, pays)
		if owned:
			row.verb = "USAR"
		found.append(row.with_prop(StringName("finish_%s" % one.id), used))
	return found


## Compra se ainda não é da equipe e passa a usar neste agente. Falso se o dinheiro não dá.
static func take(agent: AgentCube, index: int) -> bool:
	var one: FinisherData = on_sale()[index]
	if agent.finish.finisher == one:
		return false
	if not owns(one.id):
		if not agent.wallet.spend(one.price):
			return false
		_bought.append(one.id)
	_used[agent.number()] = one.id
	agent.finish.finisher = one
	return true
