class_name AgentAim
extends Node
## Para onde o agente mira: cursor quando há mouse; alvo automático no toque,
## no controle e só com teclado.

const EYE: Vector3 = Vector3(0.0, 0.5, 0.0)

@export var settings: AimSettings

var uses_pointer: bool = false
## Mira decidida pela IA; zero = mira normal.
var forced_direction: Vector3 = Vector3.ZERO

@onready var _agent: AgentCube = get_parent() as AgentCube


func _input(event: InputEvent) -> void:
	if not _agent.is_player or _agent.pilot.is_guest() or Party.by_device(event.device):
		return
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		uses_pointer = true
	elif event is InputEventScreenTouch or event is InputEventJoypadButton:
		uses_pointer = false
	if event is InputEventJoypadButton or event is InputEventKey or event is InputEventMouseButton:
		KeyBinds.on_pad = event is InputEventJoypadButton


## Direção da mira no chão. Sem alvo, a frente do agente.
func direction() -> Vector3:
	if forced_direction != Vector3.ZERO:
		return forced_direction
	if _agent.is_player and _agent.pilot.is_fed():
		var spot: Variant = _agent.pilot.aim_point()
		if spot != null:
			return _flat((spot as Vector3) - _agent.global_position)
	elif uses_pointer:
		return _pointer_direction() if _agent.get_camera() else _agent.facing()
	var target: Node3D = find_target()
	if target == null:
		return _agent.facing()
	return _flat(target.global_position - _agent.global_position)


## Inimigo escolhido pela mira automática, sem parede no meio; null se não houver.
## Quem está bloqueando deste lado só é escolhido se não houver outro.
func find_target() -> Node3D:
	var bodies: Array[Node3D] = []
	var open: Array[Node3D] = []
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var d: Damageable = node as Damageable
		if d == null or d.team != Damageable.Team.ENEMY or not d.is_alive() or d.hidden:
			continue
		if _wall_between(d.body()):
			continue
		bodies.append(d.body())
		if not d.blocks(_flat(d.body().global_position - _agent.global_position)):
			open.append(d.body())
	if not open.is_empty():
		bodies = open
	var positions: Array[Vector3] = []
	for body: Node3D in bodies:
		positions.append(body.global_position)
	var i: int = AutoAim.pick(_agent.global_position, _agent.facing(), positions, settings)
	return bodies[i] if i >= 0 else null


## Se dá para atirar neste corpo: ao alcance da mira e sem parede no meio.
func can_see(body: Node3D) -> bool:
	var life: Damageable = body.get_node_or_null("Damageable") as Damageable
	if life and life.hidden:
		return false
	var dist: float = _agent.global_position.distance_to(body.global_position)
	return dist <= settings.assist_range and not _wall_between(body)


## Primeira coisa que o tiro encontra nessa direção (vazio se nada).
func cast(dir: Vector3, reach: float, skip: Array[RID] = []) -> Dictionary:
	var from: Vector3 = _agent.global_position + EYE
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, from + dir * reach
	)
	var ignored: Array[RID] = [_agent.get_rid()]
	ignored.append_array(skip)
	query.exclude = ignored
	return _agent.get_world_3d().direct_space_state.intersect_ray(query)


## Componente de vida do corpo atingido pelo raio, ou null (parede, nada).
static func damageable_of(hit: Dictionary) -> Damageable:
	if hit.is_empty():
		return null
	var node: Node = hit["collider"] as Node
	return node.get_node_or_null("Damageable") as Damageable if node else null


## Só parede atrapalha a mira; personagens no caminho, não.
func _wall_between(body: Node3D) -> bool:
	var from: Vector3 = _agent.global_position + EYE
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		from, body.global_position + EYE
	)
	var exclude: Array[RID] = []
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var other: CollisionObject3D = node.get_parent() as CollisionObject3D
		if other:
			exclude.append(other.get_rid())
	query.exclude = exclude
	return not _agent.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Ponto do chão sob o cursor; nulo se este jogador não usa o cursor.
func pointed_spot() -> Variant:
	if _agent.pilot.is_fed():
		return _agent.pilot.aim_point()
	return _ground_under_mouse() if uses_pointer and _agent.get_camera() else null


func _pointer_direction() -> Vector3:
	var point: Variant = _ground_under_mouse()
	if point == null:
		return _agent.facing()
	var spot: Vector3 = point
	return _flat(spot - _agent.global_position)


func _ground_under_mouse() -> Variant:
	var cam: IsoCamera = _agent.get_camera()
	var mouse: Vector2 = _agent.get_viewport().get_mouse_position()
	var ground: Plane = Plane(Vector3.UP, _agent.global_position.y + EYE.y)
	return ground.intersects_ray(cam.project_ray_origin(mouse), cam.project_ray_normal(mouse))


func _flat(v: Vector3) -> Vector3:
	v.y = 0.0
	return v.normalized() if v.length() > 0.05 else _agent.facing()
