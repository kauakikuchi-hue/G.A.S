class_name AgentAbility
extends Node
## A mecânica exclusiva do número: o 5 cura, o 1 troca a formação.

const HEAL_COLOR: Color = Color(0.55, 0.85, 1.0, 0.8)

var _squad: Squad
var _cooldown: float = 0.0
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _agent: AgentCube = get_parent() as AgentCube


func setup(squad: Squad) -> void:
	_squad = squad
	name = "Ability"


func _ready() -> void:
	_sfx.stream = SfxSynth.make_click()
	_sfx.pitch_scale = 0.7
	add_child(_sfx)


func _physics_process(_delta: float) -> void:
	_cooldown = maxf(_cooldown - _squad.medic_rate(_agent), 0.0)
	if _agent.is_player and Input.is_action_just_pressed("ability"):
		request()


## De 0 (acabou de usar) a 1 (pronta).
func readiness() -> float:
	return 1.0 - _cooldown / _squad.data.heal_cooldown_frames


func request() -> void:
	if _agent.is_down():
		return
	if _agent.number() == Squad.MEDIC:
		_heal()
	elif _agent.number() == Squad.LEADER:
		_squad.next_formation()
		_squad.formation_chosen = true
		_play()


## Quem está pior por perto, contando o próprio médico; null se ninguém precisa.
func most_wounded(below: float = 1.0) -> AgentCube:
	var worst: AgentCube = null
	var lowest: float = below
	for other: AgentCube in _squad.standing():
		if _agent.global_position.distance_to(other.global_position) > _squad.data.heal_radius:
			continue
		var fraction: float = other.damageable.health / other.damageable.max_health
		if fraction < lowest:
			lowest = fraction
			worst = other
	return worst


func _heal() -> void:
	var patient: AgentCube = most_wounded()
	if _cooldown > 0.0 or patient == null:
		return
	_cooldown = _squad.data.heal_cooldown_frames
	patient.damageable.heal(_squad.data.heal_amount)
	var spot: Vector3 = patient.global_position
	GasFx.ring(_agent.get_parent(), spot, 1.6, HEAL_COLOR)
	var chest: Vector3 = Vector3.UP * 0.5
	GasFx.bolt(_agent.get_parent(), _agent.global_position + chest, spot + chest, HEAL_COLOR)
	_play()


func _play() -> void:
	_sfx.volume_db = -6.0 if _agent.is_player else -20.0
	_sfx.play()
