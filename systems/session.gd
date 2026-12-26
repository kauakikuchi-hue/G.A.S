class_name Session
extends RefCounted
## O que a equipe leva de um mapa para outro: o número do jogador, o dinheiro de todos e,
## para cada número, o gás e as melhorias dele.
## Vazia, o agente entra como a cena o montou.

const GAS: String = "res://data/gas.tres"
const LOBBY: String = "res://levels/lobby/lobby.tscn"
const MISSION: String = "res://levels/bunker/bunker.tscn"

## Jogando na run de outra pessoa: nada é gravado no disco daqui.
static var is_visitor: bool = false
## Andar em que a próxima missão começa.
static var first_floor: int = 0

static var _has_data: bool = false
static var _tag: String = ""
static var _wallet: Wallet
## Por número: {"gas": GasState, "reload_time": float, "skills": SkillSet}.
static var _members: Dictionary = {}
## Letra de antes da promoção que o clube ainda não mostrou.
static var _promoted_from: String = ""
## Missões seguidas que cumpriram a exigência do grau.
static var _streak: int = 0
## Equipamento da equipe e o que cada número veste. Fica para o próximo recruta.
static var _owned: Array[StringName] = []
static var _worn: Dictionary[int, StringName] = {}
## A conta da carreira: missões feitas e agentes que ficaram pelo caminho. O memorial da base lê a
## segunda.
static var _missions: int = 0
static var buried: int = 0


static func streak() -> int:
	return _streak


## O preço da subida, em uma linha.
static func career() -> String:
	return (
		"%d %s, %d %s"
		% [
			_missions,
			"missão" if _missions == 1 else "missões",
			buried,
			"agente enterrado" if buried == 1 else "agentes enterrados",
		]
	)


static func owns(id: StringName) -> bool:
	return _owned.has(id)


## Compra se ainda não é da equipe e veste neste agente. Falso se o dinheiro não dá.
static func wear(agent: AgentCube, gear: GearData) -> bool:
	if not owns(gear.id):
		if not agent.wallet.spend(gear.price):
			return false
		_owned.append(gear.id)
	_worn[agent.number()] = gear.id
	agent.skills.gear = gear.id
	return true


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
			squad.undertaker.bury(agent)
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


## Pontos de caminho que este número tem para gastar. Quem ainda não entrou chega com os de recruta.
static func points_of(number: int) -> int:
	var saved: Dictionary = _members.get(number, {})
	if saved.is_empty():
		return SkillTree.load_tree().start_points
	return (saved["skills"] as SkillSet).points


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
	agent.skills.gear = _worn.get(agent.number(), &"")
	agent.finish.finisher = FinisherShelf.of(agent.number())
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
	if _has_data and not is_visitor:
		RunSave.write(_tag, _wallet.money, _promoted_from, _members, _extras())


## A run inteira como dados simples, para mandar a quem entra na partida.
static func export_run() -> Dictionary:
	return RunSave.pack(_tag, _wallet.money, _promoted_from, _members, _extras())


## Assume a run que veio do host.
static func import_run(data: Dictionary) -> void:
	clear()
	_take(RunSave.checked(data), load(GAS) as GasSettings)


static func _extras() -> Dictionary:
	var worn: Dictionary = {}
	for number: int in _worn:
		worn[str(number)] = String(_worn[number])
	return {
		"streak": _streak,
		"owned": _owned.map(func(i: StringName) -> String: return i),
		"worn": worn,
		"finishers": FinisherShelf.pack(),
		"shelf": GearShelf.ids.map(func(i: StringName) -> String: return i),
		"missions": _missions,
		"buried": buried,
		"casualties": Casualties.pack(),
		"contracts": ContractBoard.pack(),
		"grudge": HeroGrudge.pack(),
	}


static func _read_extras(data: Dictionary) -> void:
	_streak = clampi(int(data.get("streak", 0)), 0, 9)
	_missions = maxi(int(data.get("missions", 0)), 0)
	buried = maxi(int(data.get("buried", 0)), 0)
	_owned = _gear_ids(data.get("owned"))
	GearShelf.ids = _gear_ids(data.get("shelf"))
	FinisherShelf.read(data.get("finishers"))
	Casualties.read(data.get("casualties"))
	ContractBoard.read(data.get("contracts"))
	HeroGrudge.read(data.get("grudge"))
	_worn = {}
	var worn: Dictionary = data["worn"] if data.get("worn") is Dictionary else {}
	for number: int in range(1, 6):
		var key: StringName = StringName(str(worn.get(str(number), "")))
		if owns(key):
			_worn[number] = key


## Só equipamentos que existem, um de cada.
static func _gear_ids(raw: Variant) -> Array[StringName]:
	var found: Array[StringName] = []
	for id: Variant in raw if raw is Array else []:
		var key: StringName = StringName(str(id))
		if GearData.exists(key) and not key in found:
			found.append(key)
	return found


## Retoma a run guardada em disco, se o jogo acabou de abrir.
static func resume(settings: GasSettings) -> void:
	if _has_data:
		return
	_take(RunSave.read(), settings)


static func _take(data: Dictionary, settings: GasSettings) -> void:
	var found: Dictionary = RunSave.members_from(data, settings)
	if found.is_empty():
		return
	_tag = data["tag"]
	_wallet = Wallet.new()
	_wallet.money = maxi(int(data.get("money", 0)), 0)
	_promoted_from = str(data.get("promoted_from", ""))
	_members = found
	_read_extras(data)
	_has_data = true


static func clear() -> void:
	_has_data = false
	_wallet = null
	_members = {}
	_promoted_from = ""
	_streak = 0
	_owned = []
	_worn = {}
	FinisherShelf.read({})
	GearShelf.ids = []
	Casualties.clear()
	ContractBoard.clear()
	HeroGrudge.clear()
	_missions = 0
	buried = 0


## Fecha a missão: paga e, se a regra do grau deixar, promove a equipe.
static func finish_mission(
	agent: AgentCube, won: bool, casualties: int, falls: int = 0, saved: int = 0
) -> void:
	var grade: GradeData = GradeTable.load_table().of_tag(agent.tag)
	if won:
		agent.wallet.add(grade.reward)
	agent.wallet.add(ContractBoard.close(won))
	var passed: bool = grade.passed(won, casualties, falls, saved)
	_streak = _streak + 1 if passed else 0
	_missions += 1
	# Missão feita, mercadoria nova no clube.
	GearShelf.ids = []
	buried += casualties
	var letter: String = grade.after_mission(passed, _streak)
	if letter != grade.letter:
		_streak = 0
		_promoted_from = grade.letter
		agent.become("%d%s" % [agent.number(), letter])


## Fim da missão, ganha ou perdida: paga, dá os pontos e volta ao clube.
static func leave_mission(
	map: Node, player: AgentCube, squad: Squad, won: bool, saved: int = 0
) -> void:
	var lost: int = squad.casualties() if squad else int(not won)
	Casualties.close_mission(squad, player)
	HeroGrudge.end_mission()
	if player.is_down():
		player.get_up(1.0)
		player.wallet.inherit(player.stats.money_kept)
		player.new_recruit()
	if won and squad:
		for agent: AgentCube in squad.members:
			if not squad.is_lost(agent):
				agent.skills.learned.points += 1
				agent.skills.learned.training += 1 + ContractBoard.training(won)
	finish_mission(player, won, lost, squad.falls if squad else 0, saved)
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
	if Online.on():
		Online.change_scene(path)
	else:
		map.get_tree().change_scene_to_file(path)
	return true
