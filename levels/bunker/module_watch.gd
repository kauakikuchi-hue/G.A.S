class_name ModuleWatch
extends TeamModule
## Câmera do vilão: o facho gira pela sala. Quem fica nele chama reforços. O 3 a desliga pelo
## painel, um tiro a quebra, e quem está escondido passa sem ser visto.

const REACH: float = 6.5
const HALF_ANGLE: float = 0.38
const TURN: float = 0.011
const SEEN_FRAMES: int = 36
const REST_FRAMES: int = 900
const VISITORS: int = 3
const CALM: Color = Color(0.9, 0.88, 0.96, 0.2)
const ALERT: Color = Color(1.0, 0.15, 0.1, 0.45)
const KIND: WorkKind = preload("res://data/work/camera.tres")
const CAMERA: PackedScene = preload("res://levels/bunker/pieces/cabeca_camera.glb")
const LIFE: float = 50.0
## Altura da câmera no poste e quanto ela cai desligada.
const HIGH: float = 1.8
const DROOP: float = 0.75

var _seen: int = 0
var _rest: int = 0
var _beam: StandardMaterial3D = GasFx.material(CALM)
## Gira com o facho; a câmera fica no poste mesmo depois de desligada.
var _head: Node3D = Node3D.new()
var _camera: Node3D = CAMERA.instantiate()
var _fan: MeshInstance3D = MeshInstance3D.new()
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	var post: Station = _add_station(KIND)
	post.done.connect(_break)
	global_position = post.place.middle()
	if post.body == null:
		post.solidify()
	var life: Damageable = Damageable.new()
	life.name = "Damageable"
	life.max_health = LIFE
	life.died.connect(_break)
	post.body.add_child(life)
	_camera.position.y = HIGH
	_head.add_child(_camera)
	post.prop.add_child(_head)
	post.raise_plate()
	var tool: SurfaceTool = SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in 10:
		var a: float = lerpf(-HALF_ANGLE, HALF_ANGLE, i / 10.0)
		var b: float = lerpf(-HALF_ANGLE, HALF_ANGLE, (i + 1) / 10.0)
		tool.add_vertex(Vector3.ZERO)
		tool.add_vertex(Vector3.BACK.rotated(Vector3.UP, b) * REACH)
		tool.add_vertex(Vector3.BACK.rotated(Vector3.UP, a) * REACH)
	_beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	_fan.mesh = tool.commit()
	_fan.material_override = _beam
	_fan.position.y = 0.06
	_fan.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(_fan)
	Sfx.dress(_sfx, &"alarm", -10.0)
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
		director.call_reinforcements(VISITORS)


func _sees_someone() -> bool:
	var ahead: Vector3 = _head.global_basis.z
	for agent: AgentCube in director.squad.standing():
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
	HitSpark.spawn(director, global_position + Vector3.UP * HIGH, HitSpark.COLOR_PLAYER, 1.6)
	_fan.queue_free()
	_camera.create_tween().tween_property(_camera, "rotation:x", DROOP, 0.4).set_trans(
		Tween.TRANS_BOUNCE
	)
	queue_free()
