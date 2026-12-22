class_name ModuleWounded
extends Node3D
## Ferido crítico: um agente de outra equipe. Só o 5 sabe o que fazer; enquanto ele trabalha,
## o barulho atrai inimigos e os outros defendem.

const HOLD: float = 480.0
const NOISE_AT: float = 0.12
const VISITORS: int = 3
const REWARD: int = 45
const HEAL: float = 40.0

var _director: BunkerDirector
var _station: Station
var _heard: bool = false
var _pulse: StandardMaterial3D = GasFx.material(Color(ShopStand.TECH, 0.9))


func setup(director: BunkerDirector) -> void:
	_director = director


func _ready() -> void:
	var body: Node3D = Clue.icon(Clue.Kind.BODIES)
	body.scale = Vector3.ONE * 1.6
	add_child(body)
	_station = Station.new().setup(_director.squad, Squad.MEDIC, HOLD)
	_station.done.connect(_saved)
	add_child(_station)
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = Vector3(0.5, 0.14, 0.14)
	mesh.material = _pulse
	for turn: float in [0.0, PI * 0.5]:
		var bar: MeshInstance3D = MeshInstance3D.new()
		bar.mesh = mesh
		bar.rotation = Vector3(0.0, PI * 0.25, turn)
		bar.position.y = 1.5
		add_child(bar)


func _physics_process(_delta: float) -> void:
	# Os sinais vitais: a cruz pulsa mais firme conforme o 5 trabalha.
	var beat: float = 0.5 + 0.5 * sin(Engine.get_physics_frames() * 0.12)
	_pulse.albedo_color.a = lerpf(beat, 1.0, _station.progress())
	if not _heard and _station.progress() > NOISE_AT:
		_heard = true
		_director.call_reinforcements(VISITORS)


func _saved() -> void:
	Coin.drop(_director, global_position, REWARD, _director.squad.player)
	GasFx.ring(_director, global_position, 5.0, ShopStand.TECH)
	for agent: AgentCube in _director.squad.standing():
		agent.damageable.heal(HEAL)
	queue_free()
