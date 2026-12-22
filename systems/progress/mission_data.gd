class_name MissionData
extends Resource
## Uma missão da escada: os andares e os graus que a recebem. Valores em data/mission_*.tres.

const ALL: Array[String] = [
	"res://data/mission_bunker.tres",
	"res://data/mission_lab.tres",
	"res://data/mission_subway.tres",
]

@export var display_name: String = ""
## Letras das equipes que vão para ela.
@export var letters: String = ""
@export var floors: Array[FloorData] = []


static func for_letter(letter: String) -> MissionData:
	for path: String in ALL:
		var mission: MissionData = load(path)
		if letter in mission.letters:
			return mission
	return load(ALL[0])
