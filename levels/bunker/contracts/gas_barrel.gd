class_name GasBarrel
extends Node3D
## O tonel de gás. Vai nas costas de uma pessoa, que anda devagar e não luta. Cai se ela cai,
## esquiva, troca de agente ou leva um golpe forte, sempre num quadrado livre da sala.

const DATA: ObjectiveData = preload("res://data/contracts/objectives.tres")
const STEEL: ShaderMaterial = preload("res://levels/bunker/surface/aco_sala.tres")
## O que quem carrega não faz.
const HANDS: Array[String] = ["Attack", "Shot"]
const TALL: float = 1.02
const RADIUS: float = 0.39
## Frisos da chapa, com as beiradas; as correias passam entre eles.
const RIBS: Array[float] = [0.02, 0.35, 0.67, 1.0]
const STRAPS: Array[float] = [0.2, 0.83]
const STRAP: Color = Color(0.5, 0.47, 0.43)
const GAS: Color = Color(0.66, 0.18, 1.0)
const DROP_SECONDS: float = 0.2

var carrier: AgentCube

var _squad: Squad
var _map: FloorMap
var _pilot: Pilot
var _body: Node3D = Node3D.new()
var _spot: BarrelSpot = BarrelSpot.new()
var _leak: CPUParticles3D = CPUParticles3D.new()
var _pose: CarryPose


func setup(squad: Squad, map: FloorMap) -> GasBarrel:
	_squad = squad
	_map = map
	name = "GasBarrel"
	# Depois de quem anda: o tonel fica sempre onde a pessoa está.
	process_physics_priority = 5
	_build()
	_spot.barrel = self
	_spot.for_guests = true
	_spot.used.connect(_on_used)
	add_child(_spot)
	_label()
	return self


func _exit_tree() -> void:
	if carrier:
		_let_go()


func is_carried() -> bool:
	return carrier != null


func cell() -> Vector2i:
	return FloorMap.cell_of(global_position)


func take(agent: AgentCube) -> void:
	if carrier or agent.is_down() or agent.is_busy():
		return
	carrier = agent
	_pilot = agent.pilot
	agent.interrupt_actions()
	agent.shot.interrupt_reload()
	agent.burden = DATA.barrel_speed
	for hand: String in HANDS:
		agent.get_node(hand).process_mode = Node.PROCESS_MODE_DISABLED
	agent.damageable.damaged.connect(_on_hit)
	_pose = CarryPose.new().setup(agent, _body)
	add_child(_pose)
	_label()
	Sfx.once(self, &"crate", -6.0)


func drop() -> void:
	if carrier == null:
		return
	var from: Vector3 = _body.global_position
	var spot: Vector3 = landing(carrier.global_position)
	_let_go()
	global_position = spot
	_body.transform = Transform3D(_body.basis, to_local(from))
	var fall: Tween = _body.create_tween().set_parallel()
	fall.tween_property(_body, "transform", Transform3D.IDENTITY, DROP_SECONDS)
	fall.chain().tween_callback(_land)
	_label()


## O quadrado livre mais perto, por dentro da sala: nunca parede, móvel, buraco nem vão de porta.
func landing(at: Vector3) -> Vector3:
	var room: Rect2i = Rect2i(FloorMap.cell_of(at) * FloorMap.CELL, Vector2i.ONE * FloorMap.CELL)
	for tile: Vector2i in PathGrid.by_distance(room.grow(-1), at):
		if not _map.grid.is_blocked(tile):
			return PathGrid.center_of(tile)
	return FloorMap.center_of(FloorMap.cell_of(at))


func _physics_process(_delta: float) -> void:
	if carrier == null:
		return
	if _must_drop():
		drop()
	else:
		global_position = Vector3(carrier.global_position.x, 0.0, carrier.global_position.z)


func _must_drop() -> bool:
	if carrier.is_down() or carrier.is_dodging() or carrier.pilot != _pilot:
		return true
	return not _squad.party.is_driven(carrier)


func _on_hit(hit: AttackData, _direction: Vector3, _point: Vector3) -> void:
	if hit.is_heavy():
		drop()


func _on_used(agent: AgentCube) -> void:
	if carrier == agent:
		drop()
	else:
		take(agent)


func _let_go() -> void:
	carrier.burden = 1.0
	for hand: String in HANDS:
		carrier.get_node(hand).process_mode = Node.PROCESS_MODE_INHERIT
	carrier.damageable.damaged.disconnect(_on_hit)
	carrier = null
	_pilot = null
	_pose.queue_free()
	_pose = null


func _land() -> void:
	Sfx.once(self, &"slam", -12.0)
	GasFx.ring(get_parent(), global_position, 1.1)
	HitSpark.dust(get_parent(), global_position + Vector3.UP * 0.1)


func _label() -> void:
	var free: Array[Node3D] = [_body]
	_spot.title = "SOLTAR" if carrier else "PEGAR"
	_spot.objects = [] as Array[Node3D] if carrier else free
	_spot.prompt_height = 2.3 if carrier else 0.0


func _build() -> void:
	add_child(_body)
	var drum: MeshInstance3D = _band(TALL * 0.5, TALL - 0.06, RADIUS, STEEL)
	(drum.mesh as CylinderMesh).cap_top = true
	_body.add_child(drum)
	for height: float in RIBS:
		_body.add_child(_rib(height))
	var plug: MeshInstance3D = _band(TALL - 0.02, 0.05, 0.07, STEEL)
	plug.position += Vector3(0.2, 0.0, 0.08)
	(plug.mesh as CylinderMesh).cap_top = true
	_body.add_child(plug)
	for height: float in STRAPS:
		_body.add_child(_band(height, 0.075, RADIUS + 0.014, _strap_paint()))
	var glow: StandardMaterial3D = GasFx.material(GAS)
	_body.add_child(_band(TALL * 0.5, 0.05, RADIUS + 0.008, glow))
	var light: OmniLight3D = OmniLight3D.new()
	light.light_color = GAS
	light.light_energy = 1.1
	light.omni_range = 2.6
	light.position = Vector3(0.0, 0.7, 0.0)
	_body.add_child(light)
	Puff.dress(_leak, 0.42, Color(GAS.darkened(0.25), 0.6))
	_leak.amount = 7
	_leak.lifetime = 1.5
	_leak.direction = Vector3(0.5, 0.6, 0.6)
	_leak.spread = 16.0
	_leak.gravity = Vector3(0.0, 0.3, 0.0)
	_leak.initial_velocity_min = 0.35
	_leak.initial_velocity_max = 0.7
	_leak.scale_amount_min = 0.6
	_leak.scale_amount_max = 1.1
	_leak.position = Vector3(0.28, TALL * 0.5, 0.3)
	_body.add_child(_leak)


func _band(height: float, wide: float, radius: float, paint: Material) -> MeshInstance3D:
	var ring: CylinderMesh = CylinderMesh.new()
	ring.top_radius = radius
	ring.bottom_radius = radius
	ring.height = wide
	ring.radial_segments = 24
	ring.rings = 0
	ring.cap_top = false
	ring.cap_bottom = false
	ring.material = paint
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = ring
	node.position.y = height
	return node


func _rib(height: float) -> MeshInstance3D:
	var ring: TorusMesh = TorusMesh.new()
	ring.inner_radius = RADIUS - 0.03
	ring.outer_radius = RADIUS + 0.03
	ring.rings = 28
	ring.ring_segments = 8
	ring.material = STEEL
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = ring
	node.position.y = height
	return node


func _strap_paint() -> StandardMaterial3D:
	var cloth: StandardMaterial3D = StandardMaterial3D.new()
	cloth.albedo_color = STRAP
	cloth.roughness = 0.95
	return cloth
