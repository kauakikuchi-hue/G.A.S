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


func _ready() -> void:
	health = max_health
	add_to_group(GROUP)


## Corpo que o golpe procura (o pai deste nó).
func body() -> Node3D:
	return get_parent() as Node3D


func is_alive() -> bool:
	return health > 0.0


## Volta com a vida cheia; com valor, troca também a vida máxima.
func revive(new_max: float = 0.0) -> void:
	if new_max > 0.0:
		max_health = new_max
	health = max_health


func take_hit(attack: AttackData, direction: Vector3, point: Vector3) -> void:
	if not is_alive():
		return
	health = maxf(health - attack.damage, 0.0)
	damaged.emit(attack, direction, point)
	if not is_alive():
		died.emit()
