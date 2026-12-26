class_name GearData
extends Resource
## Equipamento comprado no clube. Muda o jeito de jogar, não o número do dano, e fica para o
## próximo recruta. Valores em data/gear_*.tres.

const ALL: Array[String] = [
	"res://data/gear_ghillie.tres",
	"res://data/gear_night.tres",
	"res://data/gear_laser.tres",
	"res://data/gear_shock.tres",
]
const GHILLIE: StringName = &"ghillie"
const NIGHT: StringName = &"night"
const LASER: StringName = &"laser"
const SHOCK: StringName = &"shock"

@export var id: StringName = &""
@export var display_name: String = ""
## O que muda, em uma linha.
@export var effect: String = ""
@export var price: int = 100


static func load_all() -> Array[GearData]:
	var found: Array[GearData] = []
	for path: String in ALL:
		found.append(load(path) as GearData)
	return found


static func find(id_wanted: StringName) -> GearData:
	for gear: GearData in load_all():
		if gear.id == id_wanted:
			return gear
	return null


static func exists(id_wanted: StringName) -> bool:
	return find(id_wanted) != null
