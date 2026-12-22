class_name AgentAttack
extends Node3D
## Golpe do agente em três tempos (preparação, ativo, recuperação), contado em quadros
## de física. No acerto: hitstop em quem bate e em quem apanha, tremor, faísca e som.

signal hit_landed(target: Damageable)

const SWIPE_COLOR: Color = Color(1.0, 0.86, 0.2, 0.55)

@export var attack: AttackData

var _agent: AgentCube
var _frame: int = -1
var _buffered: bool = false
var _already_hit: Array[Damageable] = []
var _swipe: MeshInstance3D
var _swipe_mat: StandardMaterial3D
var _sfx_hit: AudioStreamPlayer
var _sfx_swing: AudioStreamPlayer

@onready var _aim: AgentAim = $"../Aim"
@onready var _shot: AgentShot = $"../Shot"


func _ready() -> void:
	_agent = get_parent() as AgentCube
	if attack == null:
		attack = AttackData.new()
	_swipe = _make_swipe()
	add_child(_swipe)
	_sfx_hit = _make_player(SfxSynth.make_hit(), -4.0)
	_sfx_swing = _make_player(SfxSynth.make_swing(), -12.0)


## Quadro atual do golpe (-1 parado).
func get_frame() -> int:
	return _frame


func get_phase() -> AttackTimeline.Phase:
	return AttackTimeline.phase_at(attack, _frame)


func is_attacking() -> bool:
	return _frame >= 0


## Pede um golpe. Se não dá para começar agora, guarda o pedido até poder cancelar.
func request() -> void:
	if _agent.is_down():
		return
	if AttackTimeline.can_cancel(attack, _frame):
		_start()
	else:
		_buffered = true


## Interrompe o golpe na hora (ex.: o agente caiu).
func cancel() -> void:
	_frame = -1
	_buffered = false
	_agent.move_multiplier = 1.0
	_agent.extra_velocity = Vector3.ZERO
	_swipe.visible = false


func _physics_process(_delta: float) -> void:
	if _agent.is_player and Input.is_action_just_pressed("attack"):
		request()
	if _frame < 0:
		return
	if _agent.hitstop.is_frozen():
		return
	_step()


func _start() -> void:
	_shot.cancel()
	_agent.face_now(_aim_direction())
	_frame = 0
	_buffered = false
	_already_hit.clear()
	_sfx_swing.play()


## Mira do golpe: cursor, ou o inimigo automático quando ele está perto o bastante.
func _aim_direction() -> Vector3:
	if _aim.uses_pointer:
		return _aim.direction()
	var target: Node3D = _aim.find_target()
	if target == null:
		return _agent.facing()
	var near: float = attack.reach * 1.5
	if target.global_position.distance_to(_agent.global_position) > near:
		return _agent.facing()
	return _aim.direction()


func _step() -> void:
	var phase: AttackTimeline.Phase = get_phase()
	var forward: Vector3 = _agent.facing()
	_agent.move_multiplier = attack.move_multiplier
	if phase == AttackTimeline.Phase.STARTUP or phase == AttackTimeline.Phase.ACTIVE:
		_agent.extra_velocity = forward * attack.lunge_speed
	else:
		_agent.extra_velocity = Vector3.ZERO
	if phase == AttackTimeline.Phase.ACTIVE:
		_check_hits(forward)
	_update_swipe(phase)
	_frame += 1
	if _buffered and AttackTimeline.can_cancel(attack, _frame):
		_start()
	elif get_phase() == AttackTimeline.Phase.IDLE:
		cancel()


func _check_hits(forward: Vector3) -> void:
	var origin: Vector3 = _agent.global_position
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or not target.is_alive() or _already_hit.has(target):
			continue
		var body: Node3D = target.body()
		if body == null or body == _agent:
			continue
		var pos: Vector3 = body.global_position
		if not AttackMath.in_arc(origin, forward, pos, attack.reach, attack.arc_deg):
			continue
		_already_hit.append(target)
		_land_hit(target, body)


func _land_hit(target: Damageable, body: Node3D) -> void:
	var dir: Vector3 = body.global_position - _agent.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else _agent.facing()
	var point: Vector3 = body.global_position + Vector3.UP * 0.45 - dir * 0.4
	_agent.hitstop.add_frames(attack.hitstop_frames)
	target.take_hit(attack, dir, point)
	var cam: IsoCamera = _agent.get_camera()
	if cam:
		cam.add_trauma(attack.shake_trauma, dir)
	HitSpark.spawn(_agent.get_parent(), point)
	_sfx_hit.play()
	hit_landed.emit(target)


func _update_swipe(phase: AttackTimeline.Phase) -> void:
	_swipe.global_position = _agent.global_position + Vector3.UP * 0.5
	var f: Vector3 = _agent.facing()
	_swipe.rotation = Vector3(0.0, atan2(-f.x, -f.z), 0.0)
	match phase:
		AttackTimeline.Phase.ACTIVE:
			_swipe.visible = true
			_swipe_mat.albedo_color = SWIPE_COLOR
		AttackTimeline.Phase.RECOVERY:
			var into: int = _frame - attack.startup_frames - attack.active_frames
			var fade: float = 1.0 - clampf(float(into) / 5.0, 0.0, 1.0)
			_swipe.visible = fade > 0.0
			_swipe_mat.albedo_color = Color(SWIPE_COLOR, SWIPE_COLOR.a * fade)
		_:
			_swipe.visible = false


## Leque plano à frente do agente, do tamanho real do golpe (alcance e abertura).
func _make_swipe() -> MeshInstance3D:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 12
	var half: float = deg_to_rad(attack.arc_deg * 0.5)
	var inner: float = attack.reach * 0.45
	for i: int in steps:
		var a0: float = lerpf(-half, half, float(i) / steps)
		var a1: float = lerpf(-half, half, float(i + 1) / steps)
		var d0: Vector3 = Vector3(sin(a0), 0.0, -cos(a0))
		var d1: Vector3 = Vector3(sin(a1), 0.0, -cos(a1))
		st.add_vertex(d0 * inner)
		st.add_vertex(d0 * attack.reach)
		st.add_vertex(d1 * attack.reach)
		st.add_vertex(d0 * inner)
		st.add_vertex(d1 * attack.reach)
		st.add_vertex(d1 * inner)
	_swipe_mat = StandardMaterial3D.new()
	_swipe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_swipe_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_swipe_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_swipe_mat.albedo_color = SWIPE_COLOR
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Swipe"
	node.mesh = st.commit()
	node.material_override = _swipe_mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	node.visible = false
	return node


func _make_player(stream: AudioStream, volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	player.stream = stream
	player.volume_db = volume_db
	add_child(player)
	return player
