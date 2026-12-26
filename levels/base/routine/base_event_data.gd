class_name BaseEventData
extends Resource
## Um acontecimento da folga na base, e de quanto em quanto ele aparece. Valores em
## data/base_events/, um arquivo por acontecimento.

## Nome que liga o arquivo ao roteiro (ver BaseRoutine.SCRIPTS). Não mudar.
@export var id: StringName = &""
## O que é, em português: só para se achar na lista.
@export var what_happens: String = ""
## Desligado, ele nunca acontece.
@export var is_on: bool = true
## De quantos em quantos segundos o jogo sorteia se ele acontece.
@export_range(5.0, 600.0) var draw_every_seconds: float = 60.0
## A chance em cada sorteio, em %.
@export_range(0.0, 100.0) var chance_percent: float = 20.0
## Descanso: segundos depois do fim de um até outro igual poder entrar no sorteio.
@export_range(0.0, 1200.0) var rest_seconds: float = 60.0
## Quando ele acaba, a chance de quem passou por ele ir embora em vez de voltar ao lugar, em %.
@export_range(0.0, 100.0) var leaves_after_percent: float = 0.0


static func load_all(folder: String = "res://data/base_events/") -> Array[BaseEventData]:
	var found: Array[BaseEventData] = []
	for file: String in ResourceLoader.list_directory(folder):
		found.append(load(folder + file) as BaseEventData)
	return found
