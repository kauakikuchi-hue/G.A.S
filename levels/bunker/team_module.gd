class_name TeamModule
extends Node3D
## O desafio de uma sala que pede certos números da equipe. O módulo sai de cena quando se resolve;
## os objetos em que a equipe trabalhou ficam na sala, sem uso.

var director: BunkerDirector
var cell: Vector2i
var stations: Array[Station] = []


func setup(new_director: BunkerDirector, new_cell: Vector2i) -> TeamModule:
	director = new_director
	cell = new_cell
	return self


## Onde o diretor põe as caixas que este módulo guarda.
func crate_spots() -> Array[Vector3]:
	return []


func _exit_tree() -> void:
	for station: Station in stations:
		if is_instance_valid(station):
			station.enabled = false


## Põe um objeto de trabalho a esta distância do meio do módulo.
func _add_station(
	kind: WorkKind,
	away: Vector3 = Vector3.ZERO,
	taken: Array[Vector2i] = [],
	shut: Array[Vector2i] = []
) -> Station:
	var busy: Array[Vector2i] = taken.duplicate()
	for spot: Vector3 in crate_spots():
		busy.append(PathGrid.tile_of(spot))
	var station: Station = Station.new().setup(director.squad, kind)
	station.put(director.map, global_position + away, busy, shut)
	stations.append(station)
	return station


## Se alguém com este número está de pé nesta sala.
func _is_here(number: int) -> bool:
	return director.squad.standing().any(
		func(agent: AgentCube) -> bool:
			return agent.number() == number and FloorMap.cell_of(agent.global_position) == cell
	)
