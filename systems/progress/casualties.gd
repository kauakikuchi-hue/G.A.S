class_name Casualties
extends RefCounted
## Quem ficou pelo caminho: a ficha de cada morto da carreira e os formulários que a base ainda não
## mostrou. O sentinela do Memorial levanta o primeiro caído da próxima missão, uma vez.
## Ficha: number, letter, missions, cause, path (o caminho em que era melhor, vazio = nenhum), level
## e honored (foi para o Memorial).

const DATA: CasualtyData = preload("res://data/casualties.tres")
const TOP: int = 9999

## Fichas da carreira, da mais antiga à mais nova.
static var graves: Array[Dictionary] = []
## Mortos à espera do formulário: sempre as últimas de `graves`, as mesmas fichas.
static var pending: Array[Dictionary] = []
## O Memorial levanta o primeiro que cair na próxima missão.
static var vigil: bool = false
## Missões que cada número de agora já serviu.
static var served: Dictionary[int, int] = {}
## A equipe inteira morreu: um papel só para todos os que esperam.
static var whole_team: bool = false


static func clear() -> void:
	graves = []
	pending = []
	vigil = false
	served = {}
	whole_team = false


## Quantos já morreram com este número.
static func dead_with(number: int) -> int:
	return graves.filter(func(grave: Dictionary) -> bool: return grave["number"] == number).size()


static func pack() -> Dictionary:
	var years: Dictionary = {}
	for number: int in served:
		years[str(number)] = served[number]
	return {
		"graves": graves.duplicate(true),
		"pending": pending.size(),
		"vigil": vigil,
		"served": years,
		"whole_team": whole_team,
	}


## O arquivo volta com números quebrados e pode vir de versão antiga: só entra o que se entende.
static func read(raw: Variant) -> void:
	clear()
	if not raw is Dictionary:
		return
	var data: Dictionary = raw
	for old: Variant in data["graves"] if data.get("graves") is Array else []:
		var grave: Dictionary = _checked(old)
		if not grave.is_empty():
			graves.append(grave)
	var waiting: int = clampi(_whole(data.get("pending")), 0, graves.size())
	pending = graves.slice(graves.size() - waiting)
	vigil = data.get("vigil") is bool and data["vigil"]
	whole_team = data.get("whole_team") is bool and data["whole_team"] and waiting > 0
	var years: Dictionary = data["served"] if data.get("served") is Dictionary else {}
	for number: int in range(1, Squad.SIZE + 1):
		var count: int = clampi(_whole(years.get(str(number))), 0, TOP)
		if count > 0:
			served[number] = count


## Abre a ficha de quem morreu, com a missão em que ficou. Quem ocupar o número começa do zero.
static func file(agent: AgentCube, cause: String) -> void:
	var number: int = agent.number()
	var best: SkillPath = best_path(agent.skills.learned, number)
	var grave: Dictionary = {
		"number": number,
		"letter": agent.tag.right(1),
		"missions": served.get(number, 0) + 1,
		"cause": cause,
		"path": String(best.id) if best else "",
		"level": agent.skills.learned.level(best.id) if best else 0,
		"honored": false,
	}
	graves.append(grave)
	pending.append(grave)
	served.erase(number)


## Fim da missão: ficha para quem não voltou, mais uma missão para quem voltou. A vigília do
## Memorial acaba aqui, usada ou não.
static func close_mission(squad: Squad, player: AgentCube) -> void:
	vigil = false
	if squad == null:
		if player.is_down():
			file(player, DATA.word_unknown)
		else:
			_serve(player.number())
		return
	var alive: int = 0
	for agent: AgentCube in squad.members:
		if squad.is_lost(agent) or (agent == player and agent.is_down()):
			squad.undertaker.bury(agent)
		else:
			_serve(agent.number())
			alive += 1
	whole_team = alive == 0


## O caminho do número em que ele tinha mais nível; nulo se não aprendeu nenhum. Treino não é
## caminho.
static func best_path(skills: SkillSet, number: int) -> SkillPath:
	var best: SkillPath = null
	for path: SkillPath in SkillTree.load_tree().of_number(number):
		if skills.level(path.id) > (skills.level(best.id) if best else 0):
			best = path
	return best


## O caminho desta ficha; nulo se não tinha ou se o jogo não o conhece mais.
static func path_of(grave: Dictionary) -> SkillPath:
	return SkillTree.load_tree().find(StringName(str(grave["path"])))


## Uma linha: "4F, 3 missões. Comido."
static func line(grave: Dictionary) -> String:
	var missions: int = grave["missions"]
	return (
		"%d%s, %d %s. %s"
		% [
			grave["number"],
			grave["letter"],
			missions,
			"missão" if missions == 1 else "missões",
			grave["cause"],
		]
	)


## O que o seguro paga por estas fichas juntas.
static func pension(dead: Array[Dictionary], team: bool = false) -> int:
	var total: int = 0
	for grave: Dictionary in dead:
		var years: int = grave["missions"]
		total += mini(DATA.pension_base + DATA.pension_per_mission * years, DATA.pension_max)
	return floori(total * DATA.pension_team_share) if team else total


## As fichas do próximo formulário: uma, ou todas se a equipe inteira morreu.
static func next_form() -> Array[Dictionary]:
	return pending.duplicate() if whole_team else pending.slice(0, 1)


## A ficha que dá o recruta: a única, ou a mais nova do número do jogador.
static func heir(dead: Array[Dictionary], number: int) -> Dictionary:
	for i: int in range(dead.size() - 1, -1, -1):
		if dead[i]["number"] == number:
			return dead[i]
	return dead[0]


## RECRUTA: um nível no caminho do morto para quem ocupa o número agora, ou um ponto.
static func train(grave: Dictionary, player: AgentCube) -> void:
	_recruit(grave["number"], player).receive(path_of(grave))


## MEMORIAL: nome no quadro, e uma vigília só por mais que sejam os mortos.
static func honor(dead: Array[Dictionary]) -> void:
	for grave: Dictionary in dead:
		grave["honored"] = true
	vigil = true


## O formulário foi carimbado.
static func sign_form(dead: Array[Dictionary]) -> void:
	pending = pending.slice(dead.size())
	whole_team = whole_team and not pending.is_empty()


## A palavra do laudo.
static func word(attack: AttackData, by: Node3D, victim: AgentCube) -> String:
	if by is AgentCube:
		return DATA.word_self if by == victim else DATA.word_friend
	if attack == DATA.poison:
		return DATA.word_poison
	if attack.is_shot:
		return DATA.word_shot
	return DATA.words.get(attack.death, DATA.word_unknown)


static func _serve(number: int) -> void:
	served[number] = served.get(number, 0) + 1


## O que sabe quem está neste número. Vaga ainda vazia: o recruta já entra na folha, com corpo e
## poder sorteados, para o nível aparecer nele em todas as telas.
static func _recruit(number: int, player: AgentCube) -> SkillSet:
	if number == player.number():
		return player.skills.learned
	if not Session._members.has(number):
		var gas: GasState = GasState.new(load(Session.GAS) as GasSettings)
		gas.new_run(SimClock.dice())
		Session._members[number] = {"gas": gas, "reload_time": 1.0, "skills": SkillSet.new()}
	return Session._members[number]["skills"]


static func _checked(raw: Variant) -> Dictionary:
	if not raw is Dictionary:
		return {}
	var old: Dictionary = raw
	var number: int = _whole(old.get("number"))
	if number < 1 or number > Squad.SIZE:
		return {}
	var letter: String = str(old.get("letter", "")).left(1)
	return {
		"number": number,
		"letter": letter if letter and letter in "FEDCBA" else "F",
		"missions": clampi(_whole(old.get("missions")), 1, TOP),
		"cause": str(old.get("cause", DATA.word_unknown)).left(16),
		"path": str(old.get("path", "")),
		"level": clampi(_whole(old.get("level")), 0, TOP),
		"honored": old.get("honored") is bool and old["honored"],
	}


static func _whole(raw: Variant) -> int:
	return int(raw) if raw is int or (raw is float and is_finite(raw)) else 0
