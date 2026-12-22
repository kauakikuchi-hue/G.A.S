class_name MishapBlackout
extends Mishap
## Corte de luz: o andar escurece e só a lanterna de cada um ilumina. Volta no gerador.

const HOLD: float = 150.0


func _start() -> void:
	_add_machine("hopper-high-round.glb", FloorMap.FACTORY, Vector3(1.2, 1.1, 1.2))
	_add_station(0, HOLD)
	director.set_power(false)


func _stop() -> void:
	director.set_power(true)
