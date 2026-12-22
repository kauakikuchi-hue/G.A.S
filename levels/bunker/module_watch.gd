class_name ModuleWatch
extends Node3D
## Câmera do vilão: o facho gira pela sala. Quem fica nele chama reforços. O 3 a desliga pelo
## painel, um tiro a quebra, e quem está escondido passa sem ser visto.

const REACH: float = 6.5
const HALF_ANGLE: float = 0.38
const TURN: float = 0.011
const SEEN_FRAMES: int = 36
const REST_FRAMES: int = 900
const VISITORS: int = 3
const HACK_FRAMES: float = 120.0
const CALM: Color = Color(1.0, 0.75, 0.45, 0.22)
const ALERT: Color = Color(1.0, 0.15, 0.1, 0.45)

var _director: BunkerDirector
var _seen: int = 0
var _rest: int = 0
var _beam: StandardMaterial3D = GasFx.material(CALM)
var _head: Node3D = Node3D.new()
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func setup(director: BunkerDirector) -> void:
	_director = director


func _ready() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.5, 1.8, 0.5)
	shape.shape = box
	shape.position.y = 0.9
	body.add_child(shape)
	var life: Damageable = Damageable.new()
	life.name = "Damageable"
	life.max_health = 50.0
	life.died.connect(_break)
	body.add_child(life)
	add_child(body)
	_block(Vector3(0.3, 1.6, 0.3), Vector3(0.0, 0.8, 0.0), Color(0.2, 0.21, 0.24), self)
	_block(Vector3(0.45, 0.35, 0.7), Vector3(0.0, 1.7, 0.0), Color(0.3, 0.31, 0.34), _head)
	_block(Vector3(0.22, 0.22, 0.06), Vector3(0.0, 1.7, -0.37), Color(1.0, 0.2, 0.12), _head)
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 10:
		var a: float = lerpf(-HALF_ANGLE, HALF_ANGLE, i / 10.0)
		var b: float = lerpf(-HALF_ANGLE, HALF_ANGLE, (i + 1) / 10.0)
		tool.add_vertex(Vector3.ZERO)
		tool.add_vertex(Vector3.FORWARD.rotated(Vector3.UP, b) * REACH)
		tool.add_vertex(Vector3.FORWARD.rotated(Vector3.UP, a) * REACH)
	_beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	var fan: MeshInstance3D = MeshInstance3D.new()
	fan.mesh = tool.commit()
	fan.material_override = _beam
	fan.position.y = 0.06
	fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(fan)
	add_child(_head)
	var panel: Station = Station.new().setup(_director.squad, 3, HACK_FRAMES)
	panel.position = Vector3(1.6, 0.0, 1.6)
	panel.done.connect(_break)
	add_child(panel)
	_sfx.stream = SfxSynth.make_warning()
	_sfx.volume_db = -10.0
	add_child(_sfx)


func _physics_process(_delta: float) -> void:
	_rest = maxi(_rest - 1, 0)
	if _seen == 0:
		_head.rotation.y += TURN
	var spotted: bool = _rest == 0 and _sees_someone()
	_seen = _seen + 1 if spotted else maxi(_seen - 2, 0)
	_beam.albedo_color = CALM.lerp(ALERT, float(_seen) / SEEN_FRAMES)
	_beam.albedo_color.a *= 0.3 if _rest > 0 else 1.0
	if _seen >= SEEN_FRAMES:
		_seen = 0
		_rest = REST_FRAMES
		_sfx.play()
		_director.call_reinforcements(VISITORS)


func _sees_someone() -> bool:
	var ahead: Vector3 = -_head.global_basis.z
	for agent: AgentCube in _director.squad.standing():
		if agent.skills.is_hidden():
			continue
		var to: Vector3 = agent.global_position - global_position
		to.y = 0.0
		if to.length() <= REACH and ahead.angle_to(to) <= HALF_ANGLE:
			return true
	return false


func _break() -> void:
	if is_queued_for_deletion():
		return
	HitSpark.spawn(_director, global_position + Vector3.UP * 1.6, HitSpark.COLOR_PLAYER, 1.6)
	queue_free()


func _block(size: Vector3, at: Vector3, tint: Color, on: Node3D) -> void:
	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mesh.material = mat
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	on.add_child(node)
