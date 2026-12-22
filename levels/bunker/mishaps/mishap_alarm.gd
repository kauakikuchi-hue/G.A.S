class_name MishapAlarm
extends Mishap
## Alarme: a sirene chama reforços até alguém desligar o painel. O 3 desliga na hora.

const HOLD: float = 260.0
const FIRST_CALL: int = 420
const CALL_EVERY: int = 1500
const SIREN_EVERY: int = 80
const PER_CALL: int = 2
## Com tanta gente acordada, ninguém mais vem.
const CROWD: int = 4

var _wait: int = FIRST_CALL
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	_sfx.stream = SfxSynth.make_warning()
	_sfx.pitch_scale = 0.5
	_sfx.volume_db = -14.0
	add_child(_sfx)


func _start() -> void:
	_add_machine("computer-system.glb", FloorMap.STATION, Vector3(2.0, 2.4, 2.0))
	_add_station(3, HOLD)


func _stop() -> void:
	director.set_alarm(0.0)


func _physics_process(_delta: float) -> void:
	if not _running:
		return
	var beat: int = Engine.get_physics_frames() % SIREN_EVERY
	director.set_alarm(0.5 + 0.5 * sin(TAU * beat / SIREN_EVERY))
	if beat == 0:
		_sfx.play()
	if director.is_resting():
		return
	_wait -= 1
	if _wait <= 0 and director.awake_count() < CROWD:
		_wait = CALL_EVERY
		director.call_reinforcements(PER_CALL)
