class_name AgentShot
extends Node3D
## Tiro com laser de mira: segurar mira, soltar atira. O laser fica ligado pelo menos
## a preparação inteira, para o aliado ver. Acerta o primeiro corpo, aliado ou não.

signal fired(target: Damageable)

## Amarelo = dano do jogador (código de cores).
const COLOR: Color = Color(1.0, 0.86, 0.2, 0.75)
const TRACER_FRAMES: int = 5

## Preparação = tempo mínimo de laser; recuperação = espera entre tiros; alcance = do tiro.
@export var shot: AttackData

var _aim_frames: int = -1
var _release_asked: bool = false
var _cooldown: int = 0
var _tracer_left: int = 0
var _warned: AgentMarker
var _beam: MeshInstance3D = MeshInstance3D.new()
var _beam_mat: StandardMaterial3D = StandardMaterial3D.new()
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _agent: AgentCube = get_parent() as AgentCube
@onready var _aim: AgentAim = $"../Aim"


func _ready() -> void:
	_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_beam_mat.albedo_color = COLOR
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3.ONE
	box.material = _beam_mat
	_beam.mesh = box
	_beam.top_level = true
	_beam.visible = false
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	_sfx.stream = SfxSynth.make_hit()
	_sfx.pitch_scale = 1.8
	_sfx.volume_db = -8.0
	add_child(_sfx)


func is_aiming() -> bool:
	return _aim_frames >= 0


func begin_aim() -> void:
	if is_aiming() or _cooldown > 0 or _agent.is_down() or _agent.is_busy():
		return
	_aim_frames = 0
	_release_asked = false


func release() -> void:
	_release_asked = is_aiming()


func cancel() -> void:
	_end_aim()
	_beam.visible = false


func _physics_process(_delta: float) -> void:
	_cooldown = maxi(_cooldown - 1, 0)
	_fade_tracer()
	if _agent.is_player:
		_read_input()
	if not is_aiming() or _agent.hitstop.is_frozen():
		return
	var dir: Vector3 = _aim.direction()
	_agent.face_now(dir)
	_agent.move_multiplier = _aim.settings.aim_move_multiplier
	var hit: Dictionary = _aim.cast(dir, shot.reach)
	_show_laser(dir, hit)
	_aim_frames += 1
	if _release_asked and _aim_frames >= shot.startup_frames:
		_fire(dir, hit)


func _read_input() -> void:
	if Input.is_action_pressed("shoot"):
		begin_aim()
	elif is_aiming():
		release()


func _show_laser(dir: Vector3, hit: Dictionary) -> void:
	var target: Damageable = AgentAim.damageable_of(hit)
	var ally: bool = target != null and target.team == Damageable.Team.AGENT
	_warn(target.body().get_node_or_null("Marker") as AgentMarker if ally else null)
	var s: AimSettings = _aim.settings
	_place_beam(dir, hit, s.laser_warn_width if ally else s.laser_width)
	_beam_mat.albedo_color = COLOR


func _fire(dir: Vector3, hit: Dictionary) -> void:
	_end_aim()
	_cooldown = shot.recovery_frames
	_place_beam(dir, hit, 0.12)
	_tracer_left = TRACER_FRAMES
	_agent.recoil(dir)
	_sfx.play()
	var target: Damageable = AgentAim.damageable_of(hit)
	if target:
		target.take_hit(shot, dir, hit["position"])
	if not hit.is_empty():
		HitSpark.spawn(_agent.get_parent(), hit["position"], HitSpark.COLOR_PLAYER, 0.8, -dir)
	if _agent.get_camera():
		_agent.get_camera().add_trauma(shot.shake_trauma, -dir)
	fired.emit(target)


func _end_aim() -> void:
	if is_aiming():
		_agent.move_multiplier = 1.0
	_aim_frames = -1
	_release_asked = false
	_warn(null)


func _warn(marker: AgentMarker) -> void:
	if _warned == marker:
		return
	if _warned:
		_warned.set_in_fire_line(false)
	_warned = marker
	if _warned:
		_warned.set_in_fire_line(true)


func _fade_tracer() -> void:
	if _tracer_left <= 0:
		return
	_tracer_left -= 1
	_beam_mat.albedo_color = Color(COLOR, float(_tracer_left) / TRACER_FRAMES)
	_beam.visible = _tracer_left > 0


func _place_beam(dir: Vector3, hit: Dictionary, width: float) -> void:
	var from: Vector3 = _agent.global_position + AgentAim.EYE
	var to: Vector3 = from + dir * shot.reach
	if not hit.is_empty():
		to = hit["position"]
	var length: float = maxf(from.distance_to(to), 0.01)
	_beam.visible = true
	_beam.global_position = (from + to) * 0.5
	_beam.global_basis = (
		Basis.looking_at(dir, Vector3.UP) * Basis.from_scale(Vector3(width, width, length))
	)
