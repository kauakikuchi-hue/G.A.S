class_name ModuleToxic
extends TeamModule
## Atmosfera tóxica: uma nuvem de veneno no meio da sala. O 5 lê o gás, o 3 acha o duto e o 2
## enxerga a válvula, nesta ordem; cada passo encolhe a nuvem. É veneno, não o gás dos poderes.

const ORDER: Array[WorkKind] = [
	preload("res://data/work/leitor.tres"),
	preload("res://data/work/duto.tres"),
	preload("res://data/work/valvula.tres"),
]
const RADIUS: float = 3.4
const FAR: float = 4.9
const REWARD: int = 50
## Além da nuvem, onde quem trabalha não respira veneno e a IA passa.
const MARGIN: float = AgentBrain.HAZARD_EDGE

var _step: int = 0
var _radius: float = RADIUS
var _near: bool = false
var _cloud: Node3D = Node3D.new()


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
	var inside: Array[Vector2i] = PathGrid.tiles_around(global_position, RADIUS + MARGIN)
	for i: int in ORDER.size():
		var away: Vector3 = Vector3.BACK.rotated(Vector3.UP, i * TAU / 3.0) * FAR
		var station: Station = _add_station(ORDER[i], away, inside, inside)
		station.enabled = i == 0
		station.done.connect(_advance)


func _exit_tree() -> void:
	super()
	_warn(false)


func _physics_process(_delta: float) -> void:
	_radius = move_toward(_radius, RADIUS * (1.0 - _step / float(ORDER.size())), 0.03)
	_cloud.scale = Vector3.ONE * maxf(_radius / RADIUS, 0.01)
	_warn(FloorMap.cell_of(director.squad.player.global_position) == cell)
	if SimClock.now() % MishapGasLeak.BITE_EVERY == 0:
		_bite()
	if _step == ORDER.size() and _radius <= 0.0:
		Coin.drop(director, global_position, REWARD, director.squad.player)
		queue_free()


func radius() -> float:
	return _radius


func step() -> int:
	return _step


func _advance() -> void:
	_step += 1
	GasFx.ring(director, global_position, _radius, GasFx.TECH)
	if _step < stations.size():
		stations[_step].enabled = true


## A IA fica fora da nuvem enquanto a equipe está na sala.
func _warn(near: bool) -> void:
	if near:
		director.squad.hazard = global_position
		director.squad.hazard_radius = _radius
	elif _near:
		director.squad.hazard_radius = 0.0
	_near = near


func _bite() -> void:
	var relief: float = 1.0 - minf(director.squad.skill(Squad.MEDIC, &"chem") * 2.0, 0.8)
	for agent: AgentCube in director.squad.standing():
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
