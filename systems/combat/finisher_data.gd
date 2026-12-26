class_name FinisherData
extends Resource
## Uma finalização: a aparência dela. Tempo, alcance e efeito na luta são de FinishData. As que têm
## preço são vendidas pelo barman, e cada número usa a sua.

const ALL: Array[String] = [
	"res://data/finishers/tiro.tres",
	"res://data/finishers/coronha.tres",
]
## A que todo agente já traz.
const FIRST: StringName = &"tiro"

@export var id: StringName = &""
@export var display_name: String = ""
## O que se vê, em uma linha.
@export var effect: String = ""
@export var price: int = 0
## Tiro no corpo deitado, com a arma que o agente carrega: a pose, o clarão e o som são dela, e
## nenhuma bala é gasta. Falso = golpe, com a animação de `clip`.
@export var shoots: bool = false
## Animação do golpe; precisa ter os quadros de FinishData.
@export var clip: StringName = &"finish_1"
## Som do impacto no corpo. No tiro, toca baixo junto do som da arma.
@export var sound: StringName = &"heavy"
## Tamanho do estouro no corpo.
@export var spark: float = 2.0
## Onde os pés param, em metros a partir da borda do corpo.
@export var stand_off: float = 0.1
## Quadros para chegar ao lado do corpo.
@export var approach_frames: int = 10


static func load_all() -> Array[FinisherData]:
	var found: Array[FinisherData] = []
	for path: String in ALL:
		found.append(load(path) as FinisherData)
	return found


static func find(id_wanted: StringName) -> FinisherData:
	for finisher: FinisherData in load_all():
		if finisher.id == id_wanted:
			return finisher
	return null
