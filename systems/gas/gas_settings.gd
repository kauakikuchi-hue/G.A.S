class_name GasSettings
extends Resource
## Números do gás. Valores reais em data/gas.tres.

@export var uses_per_mission: int = 3
## Parte da vida máxima original perdida a cada uso, até o fim da run.
@export var health_cost: float = 0.15
## Chance de cada uso deixar a doença do corpo.
@export var disease_chance: float = 0.0
## Quadros inalando antes de o poder começar.
@export var inhale_frames: int = 12
## Tipos de corpo que um recruta pode ter.
@export var body_types: Array[BodyType] = []
