class_name ReactionBehindYou
extends GasReaction
## Atrás de você: a esquiva perto de um inimigo termina nas costas dele.

@export var radius: float = 3.5
## Do meio do inimigo até onde o agente aparece, fora o tamanho do corpo dele.
@export var gap: float = 1.1

var _enemy: EnemyCube


func dodge_began(agent: AgentCube) -> void:
	_enemy = null
	for target: Damageable in GasPower.targets_around(agent, radius, true):
		_enemy = target.body() as EnemyCube
		if _enemy:
			ReactionFx.ghost(agent, Color(ReactionFx.HOT, 0.8), 0.9)
			return


func dodge_ended(agent: AgentCube) -> void:
	if not is_instance_valid(_enemy) or not _enemy.is_alive() or agent.is_down():
		return
	var front: Vector3 = -(_enemy.get_node("Body") as Node3D).global_basis.z.normalized()
	var spot: Vector3 = _enemy.global_position - front * (gap + _enemy.life.extra_radius)
	spot.y = agent.global_position.y
	if not _is_free(agent, _enemy.global_position, spot):
		return
	var world: Node = agent.get_parent()
	ReactionFx.breath(world, agent.global_position + CHEST, spot + CHEST, 6)
	agent.global_position = spot
	agent.velocity = Vector3.ZERO
	agent.face_now(front)
	ReactionFx.smoke(world, spot + CHEST * 0.6, 8, 2.2, 0.8)
	ReactionFx.rise(world, spot, ReactionFx.PALE, 3)
	Sfx.once(world, &"base_whiff", 0.0)


## Sem parede no caminho nem dentro do corpo de ninguém preso nela.
func _is_free(agent: AgentCube, from: Vector3, spot: Vector3) -> bool:
	var past: Vector3 = spot + (spot - from).normalized() * 0.5
	var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from + CHEST, past + CHEST, GasPower.WALLS
	)
	return agent.get_world_3d().direct_space_state.intersect_ray(ray).is_empty()
