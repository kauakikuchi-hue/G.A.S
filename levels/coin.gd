class_name Coin
extends Node3D
## Dinheiro no chão. Voa para o agente quando ele chega perto, ou de qualquer lugar no
## fim da onda.

const GROUP: StringName = &"coins"
const COLOR: Color = Color(0.45, 0.95, 0.5)
const MAGNET_RADIUS: float = 2.8
const PICK_RADIUS: float = 0.5
const POP_FRAMES: int = 16
const MAX_SPEED: float = 20.0

var value: int = 1

var _agent: AgentCube
var _frame: int = 0
var _pop: Vector3 = Vector3.ZERO
var _speed: float = 0.0
var _flying: bool = false


## Espalha um valor em poucas moedas.
static func drop(parent: Node, pos: Vector3, amount: int, agent: AgentCube) -> void:
	var count: int = clampi(ceili(amount / 5.0), 1, 6)
	for i: int in count:
		var coin: Coin = Coin.new()
		coin.value = floori(float(amount) / count) + (1 if i < amount % count else 0)
		coin._agent = agent
		coin._pop = Vector3.RIGHT.rotated(Vector3.UP, TAU * i / count + randf()) * 0.06
		parent.add_child(coin)
		coin.global_position = Vector3(pos.x, 0.15, pos.z)


## Chama a moeda de onde estiver.
func rush() -> void:
	_flying = true


## O jogador trocou de agente: a moeda procura o novo.
func retarget(agent: AgentCube) -> void:
	_agent = agent


func _ready() -> void:
	add_to_group(GROUP)
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 0.2
	disc.bottom_radius = 0.2
	disc.height = 0.08
	disc.radial_segments = 12
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = COLOR
	disc.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = disc
	node.rotation.x = PI * 0.4
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _physics_process(delta: float) -> void:
	rotation.y += delta * 5.0
	_frame += 1
	if _frame <= POP_FRAMES:
		position += _pop
		position.y = 0.15 + sin(PI * _frame / POP_FRAMES) * 0.7
		return
	if not is_instance_valid(_agent):
		queue_free()
		return
	if _agent.is_down():
		return
	var to: Vector3 = _agent.global_position + Vector3.UP * 0.4 - global_position
	if to.length() < MAGNET_RADIUS:
		_flying = true
	if not _flying:
		return
	_speed = minf(_speed + 60.0 * delta, MAX_SPEED)
	if to.length() <= maxf(PICK_RADIUS, _speed * delta):
		_agent.collect(value)
		queue_free()
		return
	global_position += to.normalized() * _speed * delta
