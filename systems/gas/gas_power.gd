class_name GasPower
extends Resource
## Base de um poder do gás. Cada poder é um módulo que muda só estes três momentos.
## Cada uso roda numa cópia, então um poder pode guardar estado próprio.

const WALLS: int = 1

@export var display_name: String = ""
@export var duration_frames: int = 300


func begin(_agent: AgentCube) -> void:
	pass


func tick(_agent: AgentCube, _frame: int) -> void:
	pass


func end(_agent: AgentCube) -> void:
	pass


## Quem pode apanhar em volta do agente, sem parede no meio, do mais perto ao mais longe.
## Fogo amigo: aliados entram, a não ser que o poder peça só inimigos. Com `at`, em volta dele.
static func targets_around(
	agent: AgentCube, radius: float, only_enemies: bool, at: Vector3 = Vector3.INF
) -> Array[Damageable]:
	var found: Array[Damageable] = []
	var from: Vector3 = at if at.is_finite() else agent.global_position
	for node: Node in agent.get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or not target.can_be_hit() or target.body() == agent:
			continue
		if only_enemies and target.team != Damageable.Team.ENEMY:
			continue
		var pos: Vector3 = target.body().global_position
		if from.distance_to(pos) > radius + target.extra_radius:
			continue
		var up: Vector3 = Vector3.UP * 0.45
		var ray: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
			from + up, pos + up, WALLS
		)
		if agent.get_world_3d().direct_space_state.intersect_ray(ray).is_empty():
			found.append(target)
	found.sort_custom(
		func(a: Damageable, b: Damageable) -> bool:
			return (
				a.body().global_position.distance_squared_to(from)
				< b.body().global_position.distance_squared_to(from)
			)
	)
	return found


## Golpe do poder: fere e avisa as reações do corpo.
static func strike(agent: AgentCube, target: Damageable, attack: AttackData) -> void:
	deal(agent, target, attack, agent.global_position)
	agent.gas.struck(target)


## Só o golpe, vindo de `from`. É o que as próprias reações usam.
static func deal(agent: AgentCube, target: Damageable, attack: AttackData, from: Vector3) -> void:
	var dir: Vector3 = target.body().global_position - from
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else agent.facing()
	var point: Vector3 = target.body().global_position + Vector3.UP * 0.45
	target.take_hit(attack, dir, point, IdleWatch.DATA.share_of(agent.driven), agent)
	HitSpark.spawn(agent.get_parent(), point, GasFx.COLOR, 1.0, dir)
