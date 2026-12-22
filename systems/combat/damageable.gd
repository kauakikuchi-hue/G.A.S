class_name Damageable
extends Node
## Coloca o dono na lista de alvos de golpe e avisa quando ele apanha ou cai.

signal damaged(attack: AttackData, direction: Vector3, point: Vector3)
signal died

enum Team { AGENT, ENEMY }

const GROUP: StringName = &"damageable"

@export var max_health: float = 100.0
@export var team: Team = Team.ENEMY

var health: float = 0.0
## Ligado durante a esquiva.
var invulnerable: bool = false
## Metros a mais para ser alcançado (corpo maior que o de um agente).
var extra_radius: float = 0.0
## Quanto chama atenção dos inimigos: 0,5 parece estar ao dobro da distância.
var aggro: float = 1.0


func _ready() -> void:
	health = max_health
	add_to_group(GROUP)


## Corpo que o golpe procura (o pai deste nó).
func body() -> Node3D:
	return get_parent() as Node3D


func is_alive() -> bool:
	return health > 0.0


func can_be_hit() -> bool:
	return is_alive() and not invulnerable


## Volta com a vida cheia; com valor, troca também a vida máxima.
func revive(new_max: float = 0.0) -> void:
	if new_max > 0.0:
		max_health = new_max
	health = max_health


## Recupera vida sem passar do máximo; não levanta quem caiu.
func heal(amount: float) -> void:
	if is_alive():
		health = minf(health + amount, max_health)


func take_hit(attack: AttackData, direction: Vector3, point: Vector3) -> void:
	if not can_be_hit():
		return
	health = maxf(health - attack.damage, 0.0)
	damaged.emit(attack, direction, point)
	if not is_alive():
		died.emit()
