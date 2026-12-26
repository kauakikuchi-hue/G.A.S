class_name AgentGas
extends Node
## Gás do agente: inala, paga com vida máxima e roda o poder sorteado por um tempo. As reações do
## corpo que servem ao poder acordam com ele e ouvem o que acontece.

signal used(power: GasPower)

const INHALE_SPEED: float = 0.5
const GLOW: ShaderMaterial = preload("res://systems/gas/gas_glow.tres")

@export var settings: GasSettings

var state: GasState
var rng: RandomNumberGenerator = SimClock.dice()
## O que o corpo veste por cima com o poder ativo; nulo = nada.
var glow: ShaderMaterial

var _inhale_left: int = 0
var _frame: int = -1
var _active: GasPower
## O poder veio de outro: não custou nada e não deixa doença.
var _gifted: bool = false
## Cópias das reações deste uso.
var _awake: Array[GasReaction] = []
## Golpes sofridos que as reações ainda não ouviram: [golpe, quem bateu].
var _blows: Array[Array] = []
var _was_dodging: bool = false
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _agent: AgentCube = get_parent() as AgentCube


func _ready() -> void:
	state = GasState.new(settings)
	state.new_run(rng)
	Sfx.dress(_sfx, &"gas", -6.0)
	add_child(_sfx)
	_listen.call_deferred()


func is_active() -> bool:
	return _active != null


## Quanto resta do poder, de 1 a 0.
func time_left() -> float:
	return 1.0 - float(_frame) / _active.duration_frames if is_active() else 0.0


## Quantos quadros este uso dura ao todo.
func duration() -> int:
	return _active.duration_frames if is_active() else 0


func extend(frames: int) -> void:
	if is_active():
		_active.duration_frames += maxi(frames, 0)


## De pé, sem poder ativo e com uso para gastar.
func can_inhale() -> bool:
	return _is_free() and state.can_use()


## Pede o gás. Um uso por vez, e nunca caído.
func request() -> void:
	if not can_inhale():
		return
	state.use()
	_agent.idle.act()
	_agent.interrupt_actions()
	_agent.damageable.set_max_fraction(state.max_fraction)
	_agent.speed_multiplier = INHALE_SPEED
	_inhale_left = settings.inhale_frames
	_sfx.play()


## Recebe o poder de outro por este tempo, de graça. Falso se já está com um.
func receive(source: GasPower, frames: int) -> bool:
	if not _is_free():
		return false
	state.dosed = true
	_start(source, true)
	_active.duration_frames = frames
	_sfx.play()
	return true


func restore_max(fraction: float) -> void:
	state.restore(fraction)
	state.cure()
	_agent.damageable.set_max_fraction(state.max_fraction)


## Corta o poder na hora (o agente caiu).
func cancel() -> void:
	_inhale_left = 0
	_agent.speed_multiplier = 1.0
	_finish(true)


## Recruta novo no lugar: corpo e poder sorteados de novo.
func new_run() -> void:
	cancel()
	state.new_run(rng)


## O poder feriu alguém.
func struck(target: Damageable) -> void:
	for reaction: GasReaction in _awake:
		reaction.struck(_agent, target)


func waved(center: Vector3) -> void:
	for reaction: GasReaction in _awake:
		reaction.waved(_agent, center)


func healed(amount: float, spare: float) -> void:
	for reaction: GasReaction in _awake:
		reaction.healed(_agent, amount, spare)


func laid(patch: GasPatch) -> void:
	for reaction: GasReaction in _awake:
		reaction.laid(_agent, patch)


func _physics_process(_delta: float) -> void:
	_agent.damageable.weakness = state.damage_taken()
	if _agent.is_player and _agent.pilot.just_pressed(&"gas") and not _is_order():
		request()
	_answer_blows()
	if _agent.hitstop.is_frozen():
		return
	if _inhale_left > 0:
		_inhale_left -= 1
		if _inhale_left == 0:
			_start(state.power, false)
		return
	if not is_active():
		return
	_watch_dodge()
	_active.tick(_agent, _frame)
	for reaction: GasReaction in _awake:
		reaction.tick(_agent, _frame)
	_frame += 1
	_update_glow()
	if _frame >= _active.duration_frames:
		var own: bool = not _gifted
		_finish(false)
		if own:
			state.roll_disease(rng)


func _is_free() -> bool:
	return not (_agent.is_down() or _agent.finish.is_active() or is_active() or _inhale_left > 0)


## No controle, Marcar segurado + Gás manda outro inalar (SquadOrders).
func _is_order() -> bool:
	return not _agent.pilot.is_guest() and _agent.pilot.pressed(&"mark")


func _start(source: GasPower, gifted: bool) -> void:
	_agent.speed_multiplier = 1.0
	_active = source.duplicate() as GasPower
	_gifted = gifted
	_frame = 0
	_was_dodging = false
	_active.begin(_agent)
	_wake_reactions(source)
	glow = GLOW
	Rumble.pulse(_agent, Rumble.HEAVY)
	GasFx.ring(_agent.get_parent(), _agent.global_position, 2.0)
	if _agent.get_camera():
		_agent.get_camera().add_trauma(0.4, Vector3.ZERO)
	used.emit(source)


func _finish(cut: bool) -> void:
	if not is_active():
		return
	_active.end(_agent)
	for reaction: GasReaction in _awake:
		reaction.ended(_agent, cut)
	_awake.clear()
	_blows.clear()
	_agent.damageable.ward = Callable()
	_active = null
	_frame = -1
	glow = null


func _wake_reactions(source: GasPower) -> void:
	for reaction: GasReaction in state.reactions:
		if reaction.suits(source):
			_awake.append(reaction.duplicate() as GasReaction)
	if not _awake.is_empty():
		_agent.damageable.ward = _swallow
	for reaction: GasReaction in _awake:
		reaction.began(_agent)
		if not _gifted:
			reaction.inhaled(_agent, source)


func _listen() -> void:
	_agent.damageable.damaged.connect(_on_hurt)
	_agent.shot.fired.connect(_on_landed.bind(false))
	(_agent.get_node("Attack") as AgentAttack).hit_landed.connect(_on_landed.bind(true))
	(_agent.get_node("Dodge") as AgentDodge).started.connect(_on_dodge)


func _swallow(attack: AttackData, direction: Vector3, by: Node3D) -> bool:
	for reaction: GasReaction in _awake:
		if reaction.swallows(_agent, attack, direction, by):
			return true
	return false


func _on_hurt(attack: AttackData, _direction: Vector3, _point: Vector3) -> void:
	if is_active() and not _awake.is_empty():
		_blows.append([attack, _agent.damageable.last_attacker])


## Fora do golpe que os causou: quem bateu ainda está no meio dele e não pode apanhar ali.
func _answer_blows() -> void:
	var blows: Array[Array] = _blows
	_blows = []
	for blow: Array in blows:
		if not is_instance_valid(blow[1]):
			continue
		for reaction: GasReaction in _awake:
			reaction.hurt(_agent, blow[0] as AttackData, blow[1] as Node3D)


func _on_landed(target: Damageable, melee: bool) -> void:
	if target == null:
		return
	for reaction: GasReaction in _awake:
		reaction.landed(_agent, target, melee)


## Uma esquiva pode emendar na outra sem quadro parado no meio.
func _on_dodge() -> void:
	if not is_active():
		return
	_end_dodge()
	_was_dodging = true
	for reaction: GasReaction in _awake:
		reaction.dodge_began(_agent)


func _watch_dodge() -> void:
	if not _was_dodging:
		return
	if not _agent.is_dodging():
		_end_dodge()
		return
	for reaction: GasReaction in _awake:
		reaction.dodging(_agent)


func _end_dodge() -> void:
	if not _was_dodging:
		return
	_was_dodging = false
	for reaction: GasReaction in _awake:
		reaction.dodge_ended(_agent)


## O gás vaza do corpo; pisca no último segundo.
func _update_glow() -> void:
	var left: int = _active.duration_frames - _frame
	glow = GLOW if left > 60 or left % 10 < 6 else null
