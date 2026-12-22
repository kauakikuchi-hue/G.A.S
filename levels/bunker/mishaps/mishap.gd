class_name Mishap
extends Node3D
## Contratempo: o que o vilão apronta no andar. Começa depois que a equipe explorou um pouco
## e acaba quando alguém o resolve numa sala guardada.

signal solved

var director: BunkerDirector
## Sala onde se resolve; nula quando é de outro jeito.
var room: FloorRoom

var _running: bool = false


func setup(new_director: BunkerDirector, new_room: FloorRoom) -> void:
	director = new_director
	room = new_room


func is_running() -> bool:
	return _running


func begin() -> void:
	_running = true
	_start()


func finish() -> void:
	if not _running:
		return
	_running = false
	_stop()
	solved.emit()


func _start() -> void:
	pass


func _stop() -> void:
	pass


## Base de trabalho no ponto especial da sala.
func _add_station(number: int, frames: float) -> Station:
	var spot: Vector3 = director.map.spots(room.cell, "s")[0]
	var station: Station = Station.new().setup(director.squad, number, frames)
	director.map.room_node(room.cell).add_child(station)
	station.global_position = spot
	station.done.connect(finish)
	return station


func _add_machine(path: String, kit: String, size: Vector3) -> void:
	var prop: Node3D = (load(kit + path) as PackedScene).instantiate()
	var parent: Node3D = director.map.room_node(room.cell)
	parent.add_child(prop)
	prop.global_position = (director.map.spots(room.cell, "s")[0] - Shop.SCREEN_DOWN * 1.7)
	prop.rotation.y = PI * 0.25
	prop.scale = size
	director.map.dress(prop, kit)
