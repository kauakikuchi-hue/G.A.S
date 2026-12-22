class_name DevourerData
extends Resource
## Números do Devorador e do mini-chefe que ele vira. Valores reais em data/devourer.tres.

@export_group("Fome")
## Abaixo desta fração da vida, o mutante vira comida.
@export var hungry_below: float = 0.7
@export var smell: float = 16.0
@export var hungry_speed: float = 1.35
@export var meal_frames: int = 180
## Espera para voltar a comer, depois de comer ou de ser interrompido.
@export var rest_frames: int = 240

@export_group("Crescimento")
@export var meals_to_boss: int = 3
@export var growth: float = 1.16
## Fração da vida máxima da presa que passa para ele.
@export var health_gain: float = 0.6
@export var heal_fraction: float = 0.5
@export var speed_gain: float = 1.1
@export var guard_deg: float = 130.0
@export var guard_turn_deg: float = 150.0
## Quadros lento de quem apanha dele, se ele comeu um controlador.
@export var grip_frames: int = 75
## Quanto do dinheiro da presa ele guarda.
@export var money_gain: float = 2.0
@export var charge: AttackData
@export var spit: AttackData

@export_group("Mini-chefe")
@export var boss_health: float = 1200.0
@export var boss_speed: float = 3.8
@export var boss_money: int = 60
@export var phase_two_at: float = 0.5
@export var phase_one: Array[AttackData] = []
@export var phase_two: Array[AttackData] = []
## Sequência: o último golpe sorteia uma destas preparações.
@export var combo: Array[AttackData] = []
@export var endings: PackedInt32Array = [22, 52]

@export_group("Postura")
@export var posture: float = 100.0
@export var posture_drain: float = 8.0
@export var posture_heavy: float = 20.0
@export var posture_back: float = 6.0
## Sobrecarga do 3: em vez de paralisar, enche isto.
@export var posture_stun: float = 40.0
@export var kneel_frames: int = 180

@export_group("Pune descuido")
@export var punish: AttackData
@export var punish_wait: int = 300
@export var punish_reach: float = 9.0
