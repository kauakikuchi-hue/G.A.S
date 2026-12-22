class_name MishapGasLeak
extends Mishap
## Gás tóxico: manchas de veneno em trechos do andar. Fechar a válvula limpa tudo; o 5 fecha
## rápido, e o caminho Química dele corta o dano. Não é o gás dos poderes.

const HOLD: float = 260.0
const RADIUS: float = 2.3
## Uma só: entre duas, a IA ia e voltava sem achar o caminho.
const PER_ROOM: int = 1
## Do centro da mancha à porta: ninguém é obrigado a pisar no veneno para passar.
const DOOR_GAP: float = 5.0
const BITE_EVERY: int = 40
const POISON: AttackData = preload("res://data/attack_poison.tres")
const COLOR: Color = Color(0.62, 0.7, 0.2, 0.34)
const EDGE: Color = Color(0.9, 0.25, 0.15, 0.55)

var _spots: Array[Vector3] = []
var _clouds: Array[Node3D] = []


func _start() -> void:
	_add_machine("pipe-large-valve.glb", FloorMap.FACTORY, Vector3(1.5, 1.5, 1.5))
	_add_station(Squad.MEDIC, HOLD)
	for cell: Vector2i in director.plan.rooms:
		if cell in [director.plan.start, director.plan.exit, room.cell]:
			continue
		var places: Array[Vector3] = director.map.spots(cell, "e").filter(_leaves_doors_free)
		for i: int in mini(PER_ROOM, places.size()):
			_add_cloud(cell, places[(i * 2 + cell.x) % places.size()])


func _leaves_doors_free(spot: Vector3) -> bool:
	return director.map.doors.all(
		func(door: FloorDoor) -> bool: return door.global_position.distance_to(spot) >= DOOR_GAP
	)


func _stop() -> void:
	director.squad.hazard_radius = 0.0
	for cloud: Node3D in _clouds:
		cloud.queue_free()
	_clouds.clear()
	_spots.clear()


func _add_cloud(cell: Vector2i, spot: Vector3) -> void:
	var cloud: Node3D = Node3D.new()
	director.map.room_node(cell).add_child(cloud)
	cloud.global_position = spot
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.6
	ball.height = 1.0
	ball.material = GasFx.material(COLOR)
	for i: int in 7:
		var puff: MeshInstance3D = MeshInstance3D.new()
		puff.mesh = ball
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var far: float = RADIUS * (0.2 + 0.1 * i)
		puff.position = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * far + Vector3.UP * 0.4
		cloud.add_child(puff)
	var rim: TorusMesh = TorusMesh.new()
	rim.inner_radius = RADIUS - 0.07
	rim.outer_radius = RADIUS
	rim.material = GasFx.material(EDGE)
	var edge: MeshInstance3D = MeshInstance3D.new()
	edge.mesh = rim
	edge.position.y = 0.05
	edge.scale.y = 0.2
	cloud.add_child(edge)
	_clouds.append(cloud)
	_spots.append(spot)


func _physics_process(_delta: float) -> void:
	if not _running:
		return
	var here: Vector3 = director.squad.player.global_position
	var nearest: Vector3 = Vector3.INF
	for spot: Vector3 in _spots:
		if spot.distance_squared_to(here) < nearest.distance_squared_to(here):
			nearest = spot
	# A IA sai da mancha mais perto.
	director.squad.hazard = nearest
	director.squad.hazard_radius = RADIUS if nearest.is_finite() else 0.0
	if SimClock.now() % BITE_EVERY == 0:
		_bite()


func _bite() -> void:
	var relief: float = 1.0 - minf(director.squad.skill(Squad.MEDIC, &"chem") * 2.0, 0.8)
	for agent: AgentCube in director.squad.standing():
		for spot: Vector3 in _spots:
			var to: Vector3 = agent.global_position - spot
			if Vector2(to.x, to.z).length() <= RADIUS:
				var chest: Vector3 = agent.global_position + Vector3.UP * 0.6
				agent.damageable.take_hit(POISON, Vector3.ZERO, chest, relief)
				break
