class_name AgentAbility
extends Node
## A mecânica exclusiva do número (tecla E): o 5 cura, o 1 troca a formação. O 3 e o 4 têm a
## deles quando aprendem o caminho.

const RALLY_FRAMES: int = 300
const RALLY_WAIT: int = 720
const CURE_LEVEL: int = 3
const HEAL_AREA: float = 3.0
const HEAL_COLOR: Color = Color(0.55, 0.85, 1.0, 0.8)

var _squad: Squad
var _cooldown: float = 0.0
var _wait: float = 1.0
var _rally_ready_at: int = 0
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
	var rate: float = _squad.medic_rate(_agent) if _agent.number() == Squad.MEDIC else 1.0
	_cooldown = maxf(_cooldown - rate, 0.0)
	if _agent.is_player and Input.is_action_just_pressed("ability"):
		request()


## De 0 (acabou de usar) a 1 (pronta).
func readiness() -> float:
	return 1.0 - _cooldown / _wait


## Se a tecla E tem espera para este agente.
func has_wait() -> bool:
	var own: AgentSkills = _agent.skills
	if _agent.number() == 3:
		return own.value(&"base") > 0.0 or own.value(&"jam") > 0.0
	return _agent.number() == Squad.MEDIC or own.value(&"grenade") > 0.0


## Caminho Moral do 1: a equipe bate mais forte por um tempo.
func rally_squad() -> void:
	var bonus: float = _agent.skills.value(&"morale")
	var now: int = Engine.get_physics_frames()
	if bonus <= 0.0 or now < _rally_ready_at or _agent.is_down():
		return
	_rally_ready_at = now + RALLY_WAIT
	for other: AgentCube in _squad.standing():
		other.skills.rally(bonus, RALLY_FRAMES)


func request() -> void:
	if _agent.is_down():
		return
	if _agent.number() == Squad.MEDIC:
		_heal()
	elif _agent.number() == Squad.LEADER:
		_squad.next_formation()
		_squad.formation_chosen = true
		_play()
	elif _cooldown <= 0.0 and has_wait():
		_use_learned()


func _start_wait(frames: float) -> void:
	_wait = frames
	_cooldown = frames


## O 3 e o 4: quem aprendeu os dois caminhos do 3 usa os dois de uma vez.
func _use_learned() -> void:
	var own: AgentSkills = _agent.skills
	if own.value(&"grenade") > 0.0:
		SkillActions.throw_grenade(_agent, own.value(&"grenade"))
		_start_wait(_squad.data.grenade_wait)
		_play()
		return
	var worked: bool = false
	if own.value(&"jam") > 0.0:
		worked = SkillActions.shock(_agent, int(own.value(&"jam")))
	if own.value(&"base") > 0.0:
		SkillActions.reinforce(_agent, _squad)
		SkillActions.supply(_agent, _squad.standing(), own.value(&"base"))
		worked = true
	if worked:
		_start_wait(_squad.data.radio_wait)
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
	_start_wait(_squad.data.heal_cooldown_frames)
	_agent.last_aid_frame = Engine.get_physics_frames()
	var extra: float = _agent.skills.value(&"heal")
	for other: AgentCube in _squad.standing():
		var near: bool = other.global_position.distance_to(patient.global_position) <= HEAL_AREA
		if other != patient and not (near and extra > 0.0):
			continue
		other.damageable.heal(_squad.data.heal_amount + extra)
		if _agent.skills.learned.level(&"heal") >= CURE_LEVEL:
			other.gas.state.cure()
	var spot: Vector3 = patient.global_position
	GasFx.ring(_agent.get_parent(), spot, HEAL_AREA if extra > 0.0 else 1.6, HEAL_COLOR)
	var chest: Vector3 = Vector3.UP * 0.5
	GasFx.bolt(_agent.get_parent(), _agent.global_position + chest, spot + chest, HEAL_COLOR)
	_play()


func _play() -> void:
	_sfx.volume_db = -6.0 if _agent.is_player else -20.0
	_sfx.play()
