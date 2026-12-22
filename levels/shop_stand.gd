class_name ShopStand
extends Node3D
## Base no chão que é acionada ficando em cima dela. Só arma depois que o agente saiu de
## cima uma vez, para nada ser comprado sem querer quando a loja abre.

signal triggered

const RADIUS: float = 0.9
const TECH: Color = Color(0.55, 0.85, 1.0)
const NEUTRAL: Color = Color(0.95, 0.95, 0.92)
const DENIED: Color = Color(0.55, 0.55, 0.58)

## Nulo na base que chama a próxima onda.
var item: ShopItem
## Falso = aparece cinza e não aciona.
var enabled: bool = true

var _agent: AgentCube
var _title: String = ""
var _hold: int = 0
var _hold_frames: int = 24
var _armed: bool = false
var _fill: MeshInstance3D
var _label: Label3D = Label3D.new()


func setup(agent: AgentCube, title: String, hold_frames: int, offer: ShopItem = null) -> void:
	_agent = agent
	_title = title
	_hold_frames = hold_frames
	item = offer


func _ready() -> void:
	var color: Color = NEUTRAL
	if item:
		var from_gas: bool = item.kind == ShopItem.Kind.GAS_USE
		color = Color(GasFx.COLOR, 1.0) if from_gas else TECH
	_disc(RADIUS, 0.04, Color(color, 0.3))
	_fill = _disc(RADIUS, 0.06, Color(color, 0.8))
	_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_label.no_depth_test = true
	_label.font_size = 56
	_label.outline_size = 16
	_label.pixel_size = 0.008
	_label.position.y = 2.7 if item else 1.3  # oferta acima da placa do agente
	add_child(_label)
	_update()


## Quem estiver em cima precisa sair e voltar, para nada ser comprado na troca.
func set_agent(agent: AgentCube) -> void:
	_agent = agent
	_hold = 0
	_armed = false


## Se o agente está na base ou bem ao lado dela.
func is_near(margin: float = 0.7) -> bool:
	var to: Vector3 = _agent.global_position - global_position
	return Vector2(to.x, to.z).length() <= RADIUS + margin


func set_title(title: String) -> void:
	_title = title


func can_trigger() -> bool:
	if item == null:
		return enabled
	return item.is_useful(_agent) and _agent.wallet.money >= item.price


func _physics_process(_delta: float) -> void:
	var to: Vector3 = _agent.global_position - global_position
	var inside: bool = Vector2(to.x, to.z).length() <= RADIUS and not _agent.is_down()
	if not inside:
		_armed = true
	_hold = _hold + 1 if inside and _armed and can_trigger() else 0
	_update()
	if _hold >= _hold_frames:
		_hold = 0
		_armed = false
		triggered.emit()


func _update() -> void:
	_fill.scale = Vector3(1, 0, 1) * (float(_hold) / _hold_frames) + Vector3(0.001, 1, 0.001)
	_label.text = "%s\n$ %d" % [_title, item.price] if item else _title
	_label.modulate = NEUTRAL if can_trigger() else DENIED


func _disc(radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh: CylinderMesh = CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.02
	mesh.radial_segments = 32
	mesh.material = GasFx.material(color)
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position.y = height
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node
