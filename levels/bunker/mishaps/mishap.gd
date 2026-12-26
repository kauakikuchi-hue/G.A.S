class_name Mishap
extends Node3D
## Contratempo: o que o vilão apronta no andar. Começa depois que a equipe explorou um pouco
## e acaba quando alguém o resolve numa sala guardada.

signal solved

var director: BunkerDirector
## Sala onde se resolve; nula quando é de outro jeito.
var room: FloorRoom
## O objeto em que se resolve; nulo quando é de outro jeito.
var station: Station

var _running: bool = false


func setup(new_director: BunkerDirector, new_room: FloorRoom) -> void:
	director = new_director
	room = new_room


func is_running() -> bool:
	return _running


func begin() -> void:
	_running = true
	if station:
		station.enabled = true
	_start()


func finish() -> void:
	if not _running:
		return
	_running = false
	if is_instance_valid(station):
		station.enabled = false
	_stop()
	solved.emit()


## Com o andar montado: deixa na sala o objeto que vai resolver o contratempo, ainda sem uso.
func furnish() -> void:
	pass


func _start() -> void:
	pass


func _stop() -> void:
	pass


## O objeto perto do ponto especial da sala, desligado até o contratempo começar.
func _add_station(kind: WorkKind) -> void:
	station = Station.new().setup(director.squad, kind)
	station.enabled = false
	station.put(director.map, director.map.spots(room.cell, "s")[0])
	station.done.connect(finish)
