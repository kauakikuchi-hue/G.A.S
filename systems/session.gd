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


static func clear() -> void:
	_has_data = false
	_wallet = null
	_gas = null


## Troca de mapa levando o agente. Só vale quando `map` é a cena aberta (nos testes não é).
static func travel(map: Node, agent: AgentCube, path: String) -> bool:
	if map.get_tree().current_scene != map:
		return false
	store(agent)
	map.get_tree().change_scene_to_file(path)
	return true
