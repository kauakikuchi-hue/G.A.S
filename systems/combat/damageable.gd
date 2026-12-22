class_name Damageable
extends Node
## Coloca o dono na lista de alvos de golpe e avisa quando ele apanha.

signal damaged(attack: AttackData, direction: Vector3, point: Vector3)

const GROUP: StringName = &"damageable"

@export var max_health: float = 100.0

var health: float = 0.0


func _ready() -> void:
	health = max_health
	add_to_group(GROUP)


## Corpo que o golpe procura (o pai deste nó).
func body() -> Node3D:
	return get_parent() as Node3D


func take_hit(attack: AttackData, direction: Vector3, point: Vector3) -> void:
	health = maxf(health - attack.damage, 0.0)
	damaged.emit(attack, direction, point)
