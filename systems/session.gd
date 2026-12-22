class_name Session
extends RefCounted
## O que o agente leva de um mapa para outro: número, dinheiro, gás e melhorias.
## Vazia, o agente entra como a cena o montou.

const LOBBY: String = "res://levels/lobby/lobby.tscn"
const MISSION: String = "res://levels/test_room.tscn"

static var _has_data: bool = false
static var _tag: String = ""
static var _wallet: Wallet
static var _gas: GasState
static var _reload_time: float = 1.0
## Letra de antes da promoção que o clube ainda não mostrou.
static var _promoted_from: String = ""


static func store(agent: AgentCube) -> void:
	_has_data = true
	_tag = agent.tag
	_wallet = agent.wallet
	_gas = agent.gas.state
	_reload_time = agent.shot.reload_time


## Entre um mapa e outro: vida e balas cheias, usos do gás de volta. A vida máxima que o
## gás levou continua perdida.
static func restore(agent: AgentCube) -> void:
	if not _has_data:
		return
	agent.become(_tag)
	agent.wallet = _wallet
	agent.gas.state = _gas
	_gas.start_mission()
	agent.shot.set_reload_time(_reload_time)
	agent.damageable.set_max_fraction(_gas.max_fraction)
	agent.damageable.health = agent.damageable.max_health


static func save() -> void:
	if _has_data:
		RunSave.write(_tag, _wallet.money, _reload_time, _promoted_from, _gas)


## Retoma a run guardada em disco, se o jogo acabou de abrir.
static func resume(settings: GasSettings) -> void:
	if _has_data:
		return
	var data: Dictionary = RunSave.read()
	var gas: GasState = RunSave.gas_from(data, settings) if not data.is_empty() else null
	if gas == null:
		return
	_tag = data["tag"]
	_wallet = Wallet.new()
	_wallet.money = maxi(int(data.get("money", 0)), 0)
	_reload_time = clampf(float(data.get("reload_time", 1.0)), 0.1, 1.0)
	_promoted_from = str(data.get("promoted_from", ""))
	_gas = gas
	_has_data = true


static func clear() -> void:
	_has_data = false
	_wallet = null
	_gas = null
	_promoted_from = ""


## Fecha a missão: paga e, se a regra do grau deixar, promove a equipe.
static func finish_mission(agent: AgentCube, won: bool, casualties: int) -> void:
	var grade: GradeData = GradeTable.load_table().of_tag(agent.tag)
	if won:
		agent.wallet.add(grade.reward)
	var letter: String = grade.after_mission(won, casualties)
	if letter != grade.letter:
		_promoted_from = grade.letter
		agent.become("%d%s" % [agent.number(), letter])


## Letra antiga, uma vez só, para o clube mostrar a troca. Vazio = não houve promoção.
static func take_promotion() -> String:
	var from: String = _promoted_from
	_promoted_from = ""
	return from


## Troca de mapa levando o agente. Só vale quando `map` é a cena aberta (nos testes não é).
static func travel(map: Node, agent: AgentCube, path: String) -> bool:
	if map.get_tree().current_scene != map:
		return false
	store(agent)
	save()
	map.get_tree().change_scene_to_file(path)
	return true
