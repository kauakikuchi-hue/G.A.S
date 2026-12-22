class_name AgentGas
extends Node
## Gás do agente: inala, paga com vida máxima e roda o poder sorteado por um tempo.

signal used(power: GasPower)

const INHALE_SPEED: float = 0.5

@export var settings: GasSettings

var state: GasState
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

var _inhale_left: int = 0
var _frame: int = -1
var _active: GasPower
var _aura: MeshInstance3D
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _agent: AgentCube = get_parent() as AgentCube


func _ready() -> void:
	state = GasState.new(settings)
	state.new_run(rng)
	_sfx.stream = SfxSynth.make_gas()
	_sfx.volume_db = -6.0
	add_child(_sfx)
	_make_aura()


func is_active() -> bool:
	return _active != null


## Quanto resta do poder, de 1 a 0.
func time_left() -> float:
	return 1.0 - float(_frame) / _active.duration_frames if is_active() else 0.0


## Pede o gás. Um uso por vez, e nunca caído.
func request() -> void:
	if _agent.is_down() or is_active() or _inhale_left > 0 or not state.use():
		return
	_agent.interrupt_actions()
	_agent.damageable.set_max_fraction(state.max_fraction)
	_agent.speed_multiplier = INHALE_SPEED
	_inhale_left = settings.inhale_frames
	_sfx.play()


func restore_max(fraction: float) -> void:
	state.restore(fraction)
	state.cure()
	_agent.damageable.set_max_fraction(state.max_fraction)


## Corta o poder na hora (o agente caiu).
func cancel() -> void:
	_inhale_left = 0
	_agent.speed_multiplier = 1.0
	_finish()


## Recruta novo no lugar: corpo e poder sorteados de novo.
func new_run() -> void:
	cancel()
	state.new_run(rng)


func _physics_process(_delta: float) -> void:
	_agent.damageable.weakness = state.damage_taken()
	if _agent.is_player and Input.is_action_just_pressed("gas"):
		request()
	if _agent.hitstop.is_frozen():
		return
	if _inhale_left > 0:
		_inhale_left -= 1
		if _inhale_left == 0:
			_start()
		return
	if not is_active():
		return
	_active.tick(_agent, _frame)
	_frame += 1
	_update_aura()
	if _frame >= _active.duration_frames:
		_finish()
		state.roll_disease(rng)


func _start() -> void:
	_agent.speed_multiplier = 1.0
	_active = state.power.duplicate() as GasPower
	_frame = 0
	_active.begin(_agent)
	_aura.visible = true
	GasFx.ring(_agent.get_parent(), _agent.global_position, 2.0)
	if _agent.get_camera():
		_agent.get_camera().add_trauma(0.4, Vector3.ZERO)
	used.emit(state.power)


func _finish() -> void:
	if not is_active():
		return
	_active.end(_agent)
	_active = null
	_frame = -1
	_aura.visible = false


## Casca roxa em volta do corpo; pisca no último segundo.
func _make_aura() -> void:
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.96, 1.06, 0.96)
	_aura = MeshInstance3D.new()
	_aura.mesh = box
	_aura.material_override = GasFx.material(Color(GasFx.COLOR, 0.45))
	_aura.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_aura.position.y = 0.47
	_aura.visible = false
	_agent.get_node("Body").add_child(_aura)


func _update_aura() -> void:
	var left: int = _active.duration_frames - _frame
	_aura.visible = left > 60 or left % 10 < 6
