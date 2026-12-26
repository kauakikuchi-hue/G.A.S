class_name MishapBlackout
extends Mishap
## Corte de luz: o andar escurece e só a lanterna de cada um ilumina. Volta no gerador.

const KIND: WorkKind = preload("res://data/work/gerador.tres")


func furnish() -> void:
	_add_station(KIND)


func _start() -> void:
	director.set_power(false)


func _stop() -> void:
	director.set_power(true)
