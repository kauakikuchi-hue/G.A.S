class_name DevourerData
extends BossData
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
## Quanto do dinheiro da presa ele guarda.
@export var money_gain: float = 2.0
@export var charge: AttackData
@export var spit: AttackData

@export_group("Mini-chefe")
@export var boss_health: float = 1200.0
@export var boss_speed: float = 3.8
@export var boss_money: int = 60
@export var boss_down_frames: int = 480
@export var boss_rise_health: float = 0.15
