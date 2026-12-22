class_name ModuleToxic
extends Node3D
## Atmosfera tóxica: uma nuvem de veneno no meio da sala. O 5 lê o gás, o 3 acha o duto e o 2
## enxerga a válvula, nesta ordem; cada passo encolhe a nuvem. É veneno, não o gás dos poderes.

const ORDER: Array[int] = [Squad.MEDIC, 3, 2]
const HOLD: float = 170.0
const RADIUS: float = 3.4
const FAR: float = 4.9
const REWARD: int = 50

var _director: BunkerDirector
var _cell: Vector2i
var _steps: Array[Station] = []
var _step: int = 0
var _radius: float = RADIUS
var _near: bool = false
var _cloud: Node3D = Node3D.new()


func setup(director: BunkerDirector, cell: Vector2i) -> void:
	_director = director
	_cell = cell


func _ready() -> void:
	add_child(_cloud)
	var ball: SphereMesh = SphereMesh.new()
	ball.radius = 0.9
	ball.height = 1.4
	ball.material = GasFx.material(MishapGasLeak.COLOR)
	for i: int in 12:
		var far: float = RADIUS * (0.12 + 0.065 * i)
		_add(ball, Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * far + Vector3.UP * 0.5)
	var rim: TorusMesh = TorusMesh.new()
	rim.inner_radius = RADIUS - 0.08
	rim.outer_radius = RADIUS
	rim.material = GasFx.material(MishapGasLeak.EDGE)
	_add(rim, Vector3.UP * 0.05).scale.y = 0.2
	for i: int in ORDER.size():
		var station: Station = Station.new().setup(_director.squad, ORDER[i], HOLD)
		station.call_distance = Station.ROOM_DISTANCE
		station.enabled = i == 0
		add_child(station)
		var away: Vector3 = Vector3.BACK.rotated(Vector3.UP, i * TAU / 3.0) * FAR
		station.global_position = _director.map.grid.free_spot(
			global_position, global_position + away
		)
		station.done.connect(_advance)
		_steps.append(station)


func _exit_tree() -> void:
	_warn(false)


func _physics_process(_delta: float) -> void:
	_radius = move_toward(_radius, RADIUS * (1.0 - _step / float(ORDER.size())), 0.03)
	_cloud.scale = Vector3.ONE * maxf(_radius / RADIUS, 0.01)
	_warn(FloorMap.cell_of(_director.squad.player.global_position) == _cell)
	if Engine.get_physics_frames() % MishapGasLeak.BITE_EVERY == 0:
		_bite()
	if _step == ORDER.size() and _radius <= 0.0:
		Coin.drop(_director, global_position, REWARD, _director.squad.player)
		queue_free()


func radius() -> float:
	return _radius


func step() -> int:
	return _step


func _advance() -> void:
	_step += 1
	GasFx.ring(_director, global_position, _radius, ShopStand.TECH)
	if _step < _steps.size():
		_steps[_step].enabled = true


## A IA fica fora da nuvem enquanto a equipe está na sala.
func _warn(near: bool) -> void:
	if near:
		_director.squad.hazard = global_position
		_director.squad.hazard_radius = _radius
	elif _near:
		_director.squad.hazard_radius = 0.0
	_near = near


func _bite() -> void:
	var relief: float = 1.0 - minf(_director.squad.skill(Squad.MEDIC, &"chem") * 2.0, 0.8)
	for agent: AgentCube in _director.squad.standing():
		var to: Vector3 = agent.global_position - global_position
		if Vector2(to.x, to.z).length() <= _radius:
			var chest: Vector3 = agent.global_position + Vector3.UP * 0.6
			agent.damageable.take_hit(MishapGasLeak.POISON, Vector3.ZERO, chest, relief)


func _add(mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cloud.add_child(node)
	return node
