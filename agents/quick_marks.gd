class_name QuickMarks
extends Node
## Marcadores rápidos: um toque aponta o chão ou marca o mutante sob a mira; segurar avisa
## perigo. Só mostra para a equipe, não muda nenhuma regra.

enum Kind { POINT, ENEMY, DANGER }

const HOLD_FRAMES: int = 24
const LIFE_FRAMES: int = 300
## Folga em volta do ponto para pegar um mutante.
const GRAB: float = 1.6
## Marcar segurado com o gás é a ordem de inalar: este aperto não marca mais nada.
const GAS_ORDER: int = -1000000
const AHEAD: float = 5.0
const DANGER_COLOR: Color = Color(1.0, 0.2, 0.14)

var _squad: Squad
var _held: Dictionary[int, int] = {}
var _marks: Dictionary[int, Node3D] = {}
var _targets: Dictionary[int, Node3D] = {}
var _ends: Dictionary[int, int] = {}


func setup(squad: Squad) -> void:
	_squad = squad
	name = "Marks"


func _physics_process(_delta: float) -> void:
	for agent: AgentCube in _squad.members:
		if agent.is_player:
			_read(agent)
	for slot: int in _marks.keys():
		_follow(slot)


func _read(agent: AgentCube) -> void:
	var slot: int = agent.pilot.slot
	if agent.pilot.pressed(&"mark"):
		_held[slot] = _held.get(slot, 0) + 1
		if slot == 0 and agent.pilot.just_pressed(&"gas"):
			_held[slot] = GAS_ORDER
		if _held[slot] == HOLD_FRAMES:
			put(agent, Kind.DANGER, _spot(agent))
	else:
		if _held.get(slot, 0) > 0 and _held[slot] < HOLD_FRAMES:
			var spot: Vector3 = _spot(agent)
			put(agent, Kind.ENEMY if _enemy_at(spot) else Kind.POINT, spot)
		_held[slot] = 0


## Um marcador por jogador: o novo substitui o antigo.
func put(agent: AgentCube, kind: Kind, spot: Vector3) -> void:
	var slot: int = agent.pilot.slot
	_erase(slot)
	var marker: AgentMarker = agent.get_node("Marker") as AgentMarker
	var node: Node3D = _draw(kind, DANGER_COLOR if kind == Kind.DANGER else marker.color())
	add_child(node)
	node.global_position = spot
	_marks[slot] = node
	_targets[slot] = _enemy_at(spot) if kind == Kind.ENEMY else null
	_ends[slot] = SimClock.now() + LIFE_FRAMES
	Sfx.once(node, &"alarm" if kind == Kind.DANGER else &"click", -14.0)


func mark_of(slot: int) -> Node3D:
	return _marks.get(slot)


func target_of(slot: int) -> Node3D:
	return _targets.get(slot)


func _follow(slot: int) -> void:
	var had: bool = _targets[slot] != null
	var target: Node3D = _targets[slot] if is_instance_valid(_targets[slot]) else null
	if target and (target.get_node("Damageable") as Damageable).is_alive():
		_marks[slot].global_position = target.global_position
	elif had or not is_same(target, _targets[slot]):
		_erase(slot)
		return
	if SimClock.now() >= _ends[slot]:
		_erase(slot)


func _erase(slot: int) -> void:
	if _marks.has(slot):
		_marks[slot].queue_free()
	_marks.erase(slot)
	_targets.erase(slot)
	_ends.erase(slot)


func _spot(agent: AgentCube) -> Vector3:
	var aim: AgentAim = agent.get_node("Aim") as AgentAim
	var found: Variant = aim.pointed_spot()
	if found == null:
		var enemy: Node3D = aim.find_target()
		found = (enemy.global_position if enemy else agent.global_position + agent.facing() * AHEAD)
	var spot: Vector3 = found
	spot.y = agent.global_position.y
	return spot


func _enemy_at(spot: Vector3) -> Node3D:
	var best: Node3D = null
	var best_dist: float = GRAB
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		if life == null or life.team != Damageable.Team.ENEMY or not life.is_alive() or life.hidden:
			continue
		var to: Vector3 = life.body().global_position - spot
		to.y = 0.0
		if to.length() < best_dist:
			best = life.body()
			best_dist = to.length()
	return best


func _draw(kind: Kind, color: Color) -> Node3D:
	var root: Node3D = Node3D.new()
	var ring: TorusMesh = TorusMesh.new()
	ring.outer_radius = 0.95 if kind == Kind.ENEMY else 0.55
	ring.inner_radius = ring.outer_radius - 0.12
	ring.material = _paint(color)
	_part(root, ring, Vector3(0.0, 0.05, 0.0)).scale.y = 0.15
	var sign_height: float = 2.6 if kind == Kind.ENEMY else 1.3
	if kind == Kind.DANGER:
		var label: Label3D = Label3D.new()
		label.text = "!"
		label.font_size = 220
		label.pixel_size = 0.006
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.modulate = color
		label.outline_size = 40
		label.position.y = sign_height
		root.add_child(label)
	else:
		var arrow: PrismMesh = PrismMesh.new()
		arrow.size = Vector3(0.6, 0.5, 0.12)
		arrow.material = _paint(color)
		_part(root, arrow, Vector3(0.0, sign_height, 0.0)).rotation_degrees = Vector3(180, 45, 0)
	return root


func _part(root: Node3D, mesh: Mesh, at: Vector3) -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
	return node


func _paint(color: Color) -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.no_depth_test = true
	mat.render_priority = 1
	return mat
