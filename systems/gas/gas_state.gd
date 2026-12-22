class_name GasState
extends RefCounted
## Regras do gás de um agente: sorteio, usos e vida máxima perdida. Sem nada visual.

var settings: GasSettings
var body: BodyType
var power: GasPower
var uses_left: int = 0
## Parte da vida máxima original que resta (1 = inteira).
var max_fraction: float = 1.0
## O poder só é conhecido depois do primeiro uso na run.
var revealed: bool = false


func _init(gas_settings: GasSettings) -> void:
	settings = gas_settings


## Recruta novo: sorteia o corpo e, dentro dele, o poder da run.
func new_run(rng: RandomNumberGenerator) -> void:
	body = settings.body_types[rng.randi_range(0, settings.body_types.size() - 1)]
	power = body.powers[rng.randi_range(0, body.powers.size() - 1)]
	max_fraction = 1.0
	revealed = false
	start_mission()


## Missão nova na mesma run: os usos voltam, a vida máxima perdida não.
func start_mission() -> void:
	uses_left = settings.uses_per_mission


## O gás nunca leva a vida máxima a zero.
func can_use() -> bool:
	return uses_left > 0 and max_fraction - settings.health_cost > 0.001


func use() -> bool:
	if not can_use():
		return false
	uses_left -= 1
	max_fraction -= settings.health_cost
	revealed = true
	return true


func can_add_use() -> bool:
	return uses_left < settings.uses_per_mission


func add_use() -> void:
	uses_left = mini(uses_left + 1, settings.uses_per_mission)


## Devolve parte da vida máxima perdida.
func restore(fraction: float) -> void:
	max_fraction = minf(max_fraction + fraction, 1.0)
