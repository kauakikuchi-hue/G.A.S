class_name WitnessLife
extends Damageable
## A vida da testemunha: golpe da equipe não fere. Quem luta ao lado não a mata sem querer.


func take_hit(
	attack: AttackData, direction: Vector3, point: Vector3, power: float = 1.0, by: Node3D = null
) -> void:
	if not by is AgentCube:
		super(attack, direction, point, power, by)
