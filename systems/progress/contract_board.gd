class_name ContractBoard
extends RefCounted
## O quadro do elevador: os três contratos à escolha e o que a equipe aceitou. Os papéis são os
## mesmos até a missão acabar, mesmo fechando o jogo no meio.

const JOBS: Array[ContractJob] = [
	preload("res://data/contracts/job_hunt.tres"),
	preload("res://data/contracts/job_witness.tres"),
	preload("res://data/contracts/job_barrel.tres"),
]
const RISKS: Array[ContractRisk] = [
	preload("res://data/contracts/risk_routine.tres"),
	preload("res://data/contracts/risk_crowd.tres"),
	preload("res://data/contracts/risk_dark.tres"),
	preload("res://data/contracts/risk_clinic.tres"),
]
const STAMP: String = "ACEITO"

## O serviço da missão já foi cumprido. A caçada só se cumpre vencendo.
static var done: bool = false

## O risco de cada serviço, na ordem de JOBS. Vazio = ninguém sorteou ainda.
static var _offers: Array[ContractRisk] = []
## O papel assinado; -1 = nenhum.
static var _signed: int = -1


static func clear() -> void:
	_offers = []
	_signed = -1
	done = false


static func pack() -> Dictionary:
	return {
		"risks": _offers.map(func(risk: ContractRisk) -> String: return risk.id),
		"signed": String(JOBS[_signed].id) if is_signed() else "",
		"done": done,
	}


## Lixo ou run antiga: o quadro volta vazio e sorteia de novo.
static func read(raw: Variant) -> void:
	clear()
	if not raw is Dictionary or not (raw as Dictionary).get("risks") is Array:
		return
	var data: Dictionary = raw
	var found: Array[ContractRisk] = []
	for id: Variant in data["risks"]:
		var risk: ContractRisk = _risk_named(str(id))
		if risk and risk not in found:
			found.append(risk)
	if found.size() != JOBS.size():
		return
	_offers = found
	for i: int in JOBS.size():
		if String(JOBS[i].id) == str(data.get("signed", "")):
			_signed = i
	done = is_signed() and data.get("done") is bool and data["done"]


## Sorteia os riscos, se ainda não há papéis. Verdadeiro se sorteou agora.
static func deal(dice: RandomNumberGenerator) -> bool:
	if not _offers.is_empty():
		return false
	var bag: Array[ContractRisk] = RISKS.duplicate()
	for i: int in JOBS.size():
		_offers.append(bag.pop_at(dice.randi_range(0, bag.size() - 1)))
	return true


static func papers() -> Array[Paper]:
	var made: Array[Paper] = []
	for i: int in _offers.size():
		var job: ContractJob = JOBS[i]
		var text: String = "%s\n%s" % [job.line, _offers[i].line]
		made.append(Paper.make(job.title, text, gain_text(i), job.id).stamped(STAMP))
	return made


static func gain_text(index: int) -> String:
	var parts: PackedStringArray = ["$ %d" % _money(index)]
	if JOBS[index].training > 0:
		parts.append("%d treino" % JOBS[index].training)
	if JOBS[index].gas_uses > 0:
		parts.append("%d gás" % JOBS[index].gas_uses)
	return " + ".join(parts)


static func accept(index: int) -> void:
	_signed = index
	done = false


static func is_signed() -> bool:
	return _signed >= 0


## Sem papel assinado, a missão é uma caçada de rotina.
static func job() -> ContractJob:
	return JOBS[maxi(_signed, 0)]


static func risk() -> ContractRisk:
	return _offers[_signed] if is_signed() and _signed < _offers.size() else RISKS[0]


## O dinheiro que o contrato paga com a missão neste fim.
static func pay(won: bool) -> int:
	return _money(_signed) if _is_earned(won) else 0


## Treinos a mais para cada agente que voltou.
static func training(won: bool) -> int:
	return job().training if _is_earned(won) else 0


## A missão acabou: paga e tira os papéis do quadro.
static func close(won: bool) -> int:
	var money: int = pay(won)
	clear()
	return money


static func _is_earned(won: bool) -> bool:
	return won and is_signed() and (done or JOBS[_signed].id == &"hunt")


static func _money(index: int) -> int:
	return roundi(JOBS[index].money * _offers[index].pay)


static func _risk_named(id: String) -> ContractRisk:
	for known: ContractRisk in RISKS:
		if String(known.id) == id:
			return known
	return null
