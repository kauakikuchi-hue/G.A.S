class_name RecruitFile
extends RefCounted
## A ficha de um número da equipe, tirada da run: o que a seleção escreve embaixo do retrato.

const STATS: AgentStats = preload("res://data/agent_cube_stats.tres")

var number: int = 1
var role: String = ""
## Vida com que entra na missão, já sem a parte que o gás levou.
var life: int = 0
## Parte da vida que sobrou do gás.
var left: float = 1.0
var disease: String = ""
var points: int = 0
## Equipamento vestido; vazio = nenhum.
var gear: StringName = &""
var paths: Array[SkillPath] = []
## Nível em cada caminho, na mesma ordem.
var levels: Array[int] = []
## Quantos já morreram com este número.
var dead: int = 0


## `run` é a run inteira, como `Session.export_run` a entrega.
static func of(wanted: int, run: Dictionary) -> RecruitFile:
	var file: RecruitFile = RecruitFile.new()
	file.number = wanted
	file.role = RoleData.of_number(wanted).display_name.to_upper()
	file.gear = StringName(str((run["worn"] as Dictionary).get(str(wanted), "")))
	file.dead = Casualties.dead_with(wanted)
	file.paths = SkillTree.load_tree().of_number(wanted)
	# Número que ainda não entrou: o que um recruta traz.
	var saved: Dictionary = (run["members"] as Dictionary).get(str(wanted), {})
	var known: SkillSet = SkillSet.new()
	if saved:
		known = SkillSet.from_data(saved["skills"], wanted)
		file.left = saved["max_fraction"]
		if saved["disease"]:
			file.disease = (load(saved["disease"]) as Disease).display_name.to_upper()
	for path: SkillPath in file.paths:
		file.levels.append(known.level(path.id))
	file.points = known.points
	var whole: float = STATS.max_health + known.value(&"front") + known.value(&"health")
	file.life = roundi(whole * file.left)
	return file
