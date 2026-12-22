class_name Session
extends RefCounted
## O que a equipe leva de um mapa para outro: o número do jogador, o dinheiro de todos e,
## para cada número, o gás e as melhorias dele.
## Vazia, o agente entra como a cena o montou.

const LOBBY: String = "res://levels/lobby/lobby.tscn"
const MISSION: String = "res://levels/bunker/bunker.tscn"

static var _has_data: bool = false
static var _tag: String = ""
static var _wallet: Wallet
## Por número: {"gas": GasState, "reload_time": float, "skills": SkillSet}.
static var _members: Dictionary = {}
## Letra de antes da promoção que o clube ainda não mostrou.
static var _promoted_from: String = ""


static func store(agent: AgentCube) -> void:
	_has_data = true
	_tag = agent.tag
	_wallet = agent.wallet
	remember(agent)


## Guarda o gás e as melhorias deste número.
static func remember(agent: AgentCube) -> void:
	_members[agent.number()] = {
		"gas": agent.gas.state,
		"reload_time": agent.shot.reload_time,
		"skills": agent.skills.learned,
	}


## Guarda a equipe. Quem se perdeu vira recruta: entra sorteado na próxima missão.
static func store_squad(squad: Squad) -> void:
	for agent: AgentCube in squad.members:
		if squad.is_lost(agent) and agent != squad.player:
			_members.erase(agent.number())
		else:
			remember(agent)


## No vestiário: guarda o número atual e assume o outro, com o gás e as melhorias dele.
static func swap_number(agent: AgentCube, number: int) -> void:
	remember(agent)
	agent.become("%d%s" % [number, agent.tag.right(1)])
	if not _members.has(number):
		agent.new_recruit()
		remember(agent)
	restore_member(agent)
	store(agent)


## Entre um mapa e outro: vida e balas cheias, usos do gás de volta. A vida máxima que o
## gás levou continua perdida.
static func restore(agent: AgentCube) -> void:
	if not _has_data:
		return
	agent.become(_tag)
	agent.wallet = _wallet
	restore_member(agent)


## Devolve a este agente o que o número dele tinha. Número novo fica como nasceu.
static func restore_member(agent: AgentCube) -> void:
	var saved: Dictionary = _members.get(agent.number(), {})
	if saved.is_empty():
		return
	var gas: GasState = saved["gas"]
	agent.gas.state = gas
	gas.start_mission()
	agent.skills.learned = saved["skills"]
	agent.shot.set_reload_time(saved["reload_time"])
	agent.damageable.set_max_fraction(gas.max_fraction)
	agent.damageable.health = agent.damageable.max_health


static func save() -> void:
	if _has_data:
		RunSave.write(_tag, _wallet.money, _promoted_from, _members)


## Retoma a run guardada em disco, se o jogo acabou de abrir.
static func resume(settings: GasSettings) -> void:
	if _has_data:
		return
	var data: Dictionary = RunSave.read()
	var found: Dictionary = RunSave.members_from(data, settings)
	if found.is_empty():
		return
	_tag = data["tag"]
	_wallet = Wallet.new()
	_wallet.money = maxi(int(data.get("money", 0)), 0)
	_promoted_from = str(data.get("promoted_from", ""))
	_members = found
	_has_data = true


static func clear() -> void:
	_has_data = false
	_wallet = null
	_members = {}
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


## Fim da missão, ganha ou perdida: paga, dá os pontos e volta ao clube.
static func leave_mission(map: Node, player: AgentCube, squad: Squad, won: bool) -> void:
	var lost: int = squad.casualties() if squad else int(not won)
	if player.is_down():
		player.get_up(1.0)
		player.wallet.inherit(player.stats.money_kept)
		player.new_recruit()
	if won and squad:
		for agent: AgentCube in squad.members:
			if not squad.is_lost(agent):
				agent.skills.learned.points += 1
	finish_mission(player, won, lost)
	travel(map, player, LOBBY, squad)


## Letra antiga, uma vez só, para o clube mostrar a troca. Vazio = não houve promoção.
static func take_promotion() -> String:
	var from: String = _promoted_from
	_promoted_from = ""
	return from


## Troca de mapa levando o agente. Só vale quando `map` é a cena aberta (nos testes não é).
static func travel(map: Node, agent: AgentCube, path: String, squad: Squad = null) -> bool:
	if map.get_tree().current_scene != map:
		return false
	if squad:
		store_squad(squad)
	store(agent)
	save()
	map.get_tree().change_scene_to_file(path)
	return true
