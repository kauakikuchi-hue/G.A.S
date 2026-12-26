class_name AgentAttack
extends Node3D
## Golpe do agente em três tempos (preparação, ativo, recuperação), contado em quadros
## de física. No acerto: hitstop em quem bate e em quem apanha, tremor, faísca e som.

signal hit_landed(target: Damageable)

## Quadros depois do golpe em que o próximo ainda conta como sequência.
const CHAIN_FRAMES: int = 16
const DRY_FRAMES: float = 7.0
## Quanto o aliado soa mais baixo.
const ALLY_QUIET: float = -8.0
const SWING_VOLUME: float = -12.0

## Golpe atual; no início, o primeiro da sequência.
@export var attack: AttackData
## Golpes seguintes, para quem emenda. O último é o finalizador.
@export var follow_ups: Array[AttackData] = []

var _agent: AgentCube
var _frame: int = -1
var _buffered: bool = false
var _combo: Array[AttackData] = []
var _combo_index: int = 0
var _chain_left: int = 0
var _swipe_meshes: Array[Mesh] = []
var _already_hit: Array[Damageable] = []
var _swipe: MeshInstance3D
var _sfx_hit: AudioStreamPlayer
var _sfx_swing: AudioStreamPlayer

@onready var _aim: AgentAim = $"../Aim"
@onready var _shot: AgentShot = $"../Shot"


func _ready() -> void:
	_agent = get_parent() as AgentCube
	if attack == null:
		attack = AttackData.new()
	_combo.append(attack)
	_combo.append_array(follow_ups)
	for i: int in _combo.size():
		_swipe_meshes.append(_make_swipe_mesh(_combo[i]))
	_swipe = _make_swipe()
	add_child(_swipe)
	_sfx_hit = _make_player(&"hit", -4.0)
	_sfx_swing = _make_player(&"swing", SWING_VOLUME)


## Quadro atual do golpe (-1 parado).
func get_frame() -> int:
	return _frame


func get_phase() -> AttackTimeline.Phase:
	return AttackTimeline.phase_at(attack, _frame)


func is_attacking() -> bool:
	return _frame >= 0


## Posição na sequência (0 = primeiro golpe).
func get_combo_index() -> int:
	return _combo_index


## Pede um golpe. Se não dá para começar agora, guarda o pedido até poder cancelar.
func request() -> void:
	if _agent.is_down() or _agent.finish.is_active():
		return
	if AttackTimeline.can_cancel(attack, _frame) and not _agent.is_dodging():
		_start()
	else:
		_buffered = true


## Interrompe o golpe na hora (ex.: o agente caiu).
func cancel() -> void:
	_frame = -1
	_buffered = false
	_chain_left = 0
	_agent.set_pose(Vector3.ONE)
	_agent.move_multiplier = 1.0
	_agent.extra_velocity = Vector3.ZERO
	_swipe.visible = false


func _physics_process(_delta: float) -> void:
	if _agent.is_player and _agent.pilot.just_pressed(&"attack"):
		if not _agent.finish.try_start():
			request()
	_chain_left = maxi(_chain_left - 1, 0)
	if _frame < 0:
		if _buffered and not _agent.is_dodging():
			_start()
		return
	if _agent.hitstop.is_frozen():
		return
	_step()


func _start() -> void:
	_agent.idle.act()
	var chained: bool = is_attacking() or _chain_left > 0
	_combo_index = (_combo_index + 1) % _combo.size() if chained else 0
	attack = _combo[_combo_index]
	_swipe.mesh = _swipe_meshes[_combo_index]
	FxArt.vary(_swipe)
	_shot.cancel()
	_shot.interrupt_reload()
	_agent.face_now(_aim_direction())
	_sfx_swing.volume_db = SWING_VOLUME + (0.0 if _agent.driven else ALLY_QUIET)
	_sfx_swing.pitch_scale = 0.7 if attack.is_heavy() else 1.0 + 0.12 * _combo_index
	_frame = 0
	_buffered = false
	_already_hit.clear()
	_sfx_swing.play()


## Mira do golpe: cursor, ou o inimigo automático quando ele está perto o bastante.
func _aim_direction() -> Vector3:
	if _aim.uses_pointer or _aim.forced_direction != Vector3.ZERO:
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
	_update_pose(phase)
	_frame += 1
	if _buffered and AttackTimeline.can_cancel(attack, _frame):
		_start()
	elif get_phase() == AttackTimeline.Phase.IDLE:
		cancel()
		_chain_left = CHAIN_FRAMES


## Corpo do cubo conta o golpe: encolhe na preparação, estica no acerto.
func _update_pose(phase: AttackTimeline.Phase) -> void:
	var force: float = 1.6 if attack.is_heavy() else 1.0
	match phase:
		AttackTimeline.Phase.STARTUP:
			_agent.set_pose(Vector3(1.0 + 0.12 * force, 1.0 - 0.15 * force, 1.0 - 0.15 * force))
		AttackTimeline.Phase.ACTIVE:
			_agent.set_pose(Vector3(1.0 - 0.1 * force, 1.0, 1.0 + 0.3 * force))
		_:
			_agent.relax_pose()


func _check_hits(forward: Vector3) -> void:
	var origin: Vector3 = _agent.global_position
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var target: Damageable = node as Damageable
		if target == null or not target.can_be_hit() or _already_hit.has(target):
			continue
		var body: Node3D = target.body()
		if body == null or body == _agent:
			continue
		var pos: Vector3 = body.global_position
		if not AttackMath.in_arc(
			origin, forward, pos, attack.reach + target.extra_radius, attack.arc_deg
		):
			continue
		_already_hit.append(target)
		_land_hit(target, body)


func _land_hit(target: Damageable, body: Node3D) -> void:
	var dir: Vector3 = body.global_position - _agent.global_position
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.001 else _agent.facing()
	var point: Vector3 = body.global_position + Vector3.UP * 0.45 - dir * 0.4
	_agent.hitstop.add_frames(attack.hitstop_frames)
	target.take_hit(attack, dir, point, _agent.skills.power(), _agent)
	var cam: IsoCamera = _agent.get_camera()
	if cam:
		cam.add_trauma(attack.shake_trauma, dir)
	var power: float = 1.7 if attack.is_heavy() else 1.0
	var volume: float = 0.0 if attack.is_heavy() else -4.0
	if _agent.driven:
		HitSpark.spawn(_agent.get_parent(), point, HitSpark.COLOR_PLAYER, power, dir)
	else:
		HitSpark.dust(_agent.get_parent(), point)
		volume += ALLY_QUIET
	Sfx.dress(_sfx_hit, &"heavy" if attack.is_heavy() else &"hit", volume)
	_sfx_hit.pitch_scale = 1.0 if attack.is_heavy() else 1.0 + 0.1 * _combo_index
	_sfx_hit.play()
	Rumble.pulse(_agent, Rumble.HEAVY if attack.is_heavy() else Rumble.LIGHT)
	hit_landed.emit(target)


func _update_swipe(phase: AttackTimeline.Phase) -> void:
	_swipe.global_position = _agent.global_position + Vector3.UP * 0.5
	var f: Vector3 = _agent.facing()
	_swipe.rotation = Vector3(0.0, atan2(-f.x, -f.z), 0.0)
	match phase:
		AttackTimeline.Phase.ACTIVE:
			_swipe.visible = _agent.driven
			FxArt.erode(_swipe, 0.0)
		AttackTimeline.Phase.RECOVERY:
			var into: int = _frame - attack.startup_frames - attack.active_frames
			_swipe.visible = _agent.driven and into < DRY_FRAMES
			FxArt.erode(_swipe, into / DRY_FRAMES)
		_:
			_swipe.visible = false


## Leque plano à frente do agente, do tamanho real do golpe (alcance e abertura). O corte
## acompanha o arco.
func _make_swipe_mesh(a: AttackData) -> Mesh:
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps: int = 12
	var half: float = deg_to_rad(a.arc_deg * 0.5)
	var inner: float = a.reach * 0.4
	for i: int in steps:
		var a0: float = lerpf(-half, half, float(i) / steps)
		var a1: float = lerpf(-half, half, float(i + 1) / steps)
		var d0: Vector3 = Vector3(sin(a0), 0.0, -cos(a0))
		var d1: Vector3 = Vector3(sin(a1), 0.0, -cos(a1))
		var u0: float = float(i) / steps
		var u1: float = float(i + 1) / steps
		for corner: Array in [
			[d0 * inner, u0, 1.0],
			[d0 * a.reach, u0, 0.0],
			[d1 * a.reach, u1, 0.0],
			[d0 * inner, u0, 1.0],
			[d1 * a.reach, u1, 0.0],
			[d1 * inner, u1, 1.0],
		]:
			st.set_uv(Vector2(corner[1], corner[2]))
			st.add_vertex(corner[0])
	return st.commit()


func _make_swipe() -> MeshInstance3D:
	var node: MeshInstance3D = MeshInstance3D.new()
	node.name = "Swipe"
	node.mesh = _swipe_meshes[0]
	node.material_override = FxArt.ink(FxArt.SLASH)
	FxArt.paint(node, HitSpark.COLOR_PLAYER)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.top_level = true
	node.visible = false
	return node


func _make_player(sound: StringName, volume_db: float) -> AudioStreamPlayer:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	Sfx.dress(player, sound, volume_db)
	add_child(player)
	return player
