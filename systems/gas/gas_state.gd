class_name GasState
extends RefCounted
## Regras do gás de um agente: sorteio, usos e vida máxima perdida. Sem nada visual.

var settings: GasSettings
var body: BodyType
var power: GasPower
var uses_left: int = 0
## Parte da vida máxima original que resta (1 = inteira).
var max_fraction: float = 1.0
## Fração do custo normal de cada uso (caminho Química do 5).
var cost_scale: float = 1.0
## Tem gás no corpo desde a última vez que foi limpo: ao ser levantado, solta a nuvem.
var dosed: bool = false
## O poder só é conhecido depois do primeiro uso na run.
var revealed: bool = false
## Doença que ficou no corpo; null = saudável.
var disease: Disease


func _init(gas_settings: GasSettings) -> void:
	settings = gas_settings


## Recruta novo: sorteia o corpo e, dentro dele, o poder da run.
func new_run(rng: RandomNumberGenerator) -> void:
	body = settings.body_types[rng.randi_range(0, settings.body_types.size() - 1)]
	power = body.powers[rng.randi_range(0, body.powers.size() - 1)]
	max_fraction = 1.0
	revealed = false
	disease = null
	start_mission()


## Missão nova na mesma run: os usos voltam, a vida máxima perdida não.
func start_mission() -> void:
	uses_left = settings.uses_per_mission
	dosed = false


## O gás nunca leva a vida máxima a zero.
func can_use() -> bool:
	return uses_left > 0 and max_fraction - settings.health_cost * cost_scale > 0.001


func use() -> bool:
	if not can_use():
		return false
	uses_left -= 1
	dosed = true
	max_fraction -= settings.health_cost * cost_scale
	revealed = true
	return true


func can_add_use() -> bool:
	return uses_left < settings.uses_per_mission


func add_use() -> void:
	uses_left = mini(uses_left + 1, settings.uses_per_mission)


## Devolve parte da vida máxima perdida.
func restore(fraction: float) -> void:
	max_fraction = minf(max_fraction + fraction, 1.0)


## Efeito que sobra depois do poder: às vezes o corpo adoece.
func roll_disease(rng: RandomNumberGenerator) -> bool:
	if disease or body.disease == null or rng.randf() >= settings.disease_chance:
		return false
	disease = body.disease
	return true


func cure() -> void:
	disease = null


func speed() -> float:
	return disease.speed if disease else 1.0


func aim_spread_deg() -> float:
	return disease.aim_spread_deg if disease else 0.0


func damage_taken() -> float:
	return disease.damage_taken if disease else 1.0


## O gás sai do corpo: acaba a doença, a vida máxima gasta não volta. Diz se havia gás.
func flush() -> bool:
	var had: bool = dosed
	dosed = false
	cure()
	return had
