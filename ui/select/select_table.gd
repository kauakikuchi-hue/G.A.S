class_name SelectTable
extends RefCounted
## A regra da seleção: quem está sentado, em que número cada um parou e quem já confirmou. Um número
## por pessoa. Sem nada visual.

## Lugar -> número em que ele está parado.
var at: Dictionary[int, int] = {}

var _decided: Array[int] = []


## Senta neste lugar. Sem número pedido, ou com um que alguém já levou, começa no primeiro livre.
func sit(slot: int, wanted: int = 0) -> void:
	at[slot] = wanted if wanted > 0 and owner_of(wanted) < 0 else _first_open()


## Levanta e solta o número.
func rise(slot: int) -> void:
	at.erase(slot)
	_decided.erase(slot)


func is_ready(slot: int) -> bool:
	return slot in _decided


func ready_count() -> int:
	return _decided.size()


## O lugar que já confirmou este número; -1 se ninguém.
func owner_of(number: int) -> int:
	for slot: int in _decided:
		if at[slot] == number:
			return slot
	return -1


## Parado num número que é de outro.
func is_taken(slot: int) -> bool:
	return owner_of(at[slot]) not in [-1, slot]


## Todos sentados e decididos.
func is_settled() -> bool:
	return not at.is_empty() and _decided.size() == at.size()


## As ordens deste quadro (lugar -> `SelectCode`), sempre do lugar menor para o maior: no empate o
## menor leva o número. Devolve quem confirmou e foi recusado.
func obey(orders: Dictionary[int, int]) -> Array[int]:
	var refused: Array[int] = []
	var slots: Array[int] = []
	slots.assign(orders.keys())
	slots.sort()
	for slot: int in slots:
		if at.has(slot) and not _obey_one(slot, orders[slot]):
			refused.append(slot)
	return refused


## O vizinho deste número, em volta.
static func beside(number: int, way: int) -> int:
	return posmod(number - 1 + way, Squad.SIZE) + 1


func _obey_one(slot: int, code: int) -> bool:
	if code == SelectCode.UNDO:
		_decided.erase(slot)
		return true
	var number: int = SelectCode.number_of(code)
	if number == 0 or is_ready(slot):
		return true
	at[slot] = number
	if not SelectCode.is_confirm(code):
		return true
	if owner_of(number) >= 0:
		return false
	_decided.append(slot)
	return true


func _first_open() -> int:
	for number: int in range(1, Squad.SIZE + 1):
		if number not in at.values():
			return number
	return 1
