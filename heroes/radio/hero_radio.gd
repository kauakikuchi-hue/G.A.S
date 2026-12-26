class_name HeroRadio
extends Node3D
## O rádio do 3: a chamada do herói, uma por missão, em qualquer hora. Enquanto ele não chega, os
## mutantes ouvem e vêm em hordas, e quem está com o 3 joga no rádio para adiantar a chegada. Sem
## o vilão nem um capanga de pé quando ele chega, foi à toa: ele se ofende e vai embora.

signal called(data: HeroData)
signal arrived(data: HeroData)
## Fim de uma rodada no rádio. Zero: a rodada caiu, sem mexer no tempo.
signal played(frames: int)

enum State { FREE, WAITING, HERE, SPENT }

const CALLER: int = 3
const GESTURE_EVERY: int = 60

var director: BunkerDirector
var state: State = State.FREE
var hero: Hero
var data: HeroData
## Quadros que faltam e o total, para a barra.
var left: int = 0
var total: int = 1
## A rodada em curso, a última que acabou e por quanto tempo o resultado ainda aparece.
var game: RadioGame
var result: int = 0
var result_left: int = 0
## Quem está com o rádio na mão; nulo se é a IA ou ninguém.
var operator: AgentCube

var _rules: RadioData = RadioData.load_data()
var _rng: RandomNumberGenerator
var _pilot: Pilot
var _still: Pilot
var _games: Array[RadioGame] = []
var _last: int = -1
var _wave: int = 0
var _wave_left: int = 0
var _ally_left: int = 0
var _gesture_left: int = 0
var _horde: Array[EnemyCube] = []
var _choosing: PaperScreen


func setup(new_director: BunkerDirector) -> HeroRadio:
	director = new_director
	name = "HeroRadio"
	director.floor_started.connect(_on_floor)
	return self


## Liga o rádio aos agentes; a equipe já precisa estar montada.
func listen() -> void:
	for agent: AgentCube in director.squad.members:
		var ability: AgentAbility = agent.get_node("Ability")
		ability.radio_asked.connect(ask.bind(agent))
		agent.damageable.damaged.connect(_on_hurt.bind(agent))


func _exit_tree() -> void:
	drop()


## Se ainda dá para mexer nele: falta chamar ou falta o herói chegar.
func is_useful() -> bool:
	return state in [State.FREE, State.WAITING] and _is_on_duty()


## Segundos até ele chegar, para mostrar.
func seconds() -> int:
	return ceili(float(left) / Engine.physics_ticks_per_second)


func is_playing(agent: AgentCube) -> bool:
	return operator == agent


## O 3 de pé; nulo se ele está no chão.
func caller() -> AgentCube:
	for agent: AgentCube in director.squad.standing():
		if agent.number() == CALLER:
			return agent
	return null


## Quem está com o 3 segurou o E.
func ask(agent: AgentCube) -> void:
	if not is_useful() or agent.is_down() or is_instance_valid(_choosing):
		Sfx.once(self, &"code_bad", -14.0)
		return
	if state == State.WAITING:
		take(agent)
		return
	_choosing = PaperScreen.open(
		self, "CHAMAR QUEM?", papers(), "Uma chamada por missão", agent.pilot
	)
	_choosing.closable()
	_choosing.picked.connect(_on_picked.bind(agent))


func papers() -> Array[Paper]:
	var heroes: Array[HeroData] = HeroBook.load_heroes()
	var letter: String = director.squad.player.tag.right(1)
	var all: Array[Paper] = []
	for one: HeroData in heroes:
		var seconds_away: String = "%d s" % (one.arrive_frames / Engine.physics_ticks_per_second)
		var image: StringName = StringName("call_" + one.display_name.to_lower())
		var paper: Paper = Paper.make(one.display_name.to_upper(), one.pitch, seconds_away, image)
		paper.refusal = HeroBook.refusal(one, letter, heroes)
		all.append(paper.stamped("CHAMADO", GasFx.TECH))
	return all


func call_hero(new_data: HeroData) -> void:
	if state != State.FREE:
		return
	state = State.WAITING
	data = new_data
	left = data.arrive_frames
	total = left
	_rng = SimClock.dice()
	_wave_left = _rules.horde_every / 2
	_ally_left = _rules.ally_every
	director.wake_near()
	called.emit(data)


## Pega o rádio: o corpo para e o comando passa a valer nos jogos.
func take(agent: AgentCube) -> void:
	if operator or state != State.WAITING or agent.is_down():
		return
	operator = agent
	_pilot = agent.pilot
	_still = Pilot.still(_pilot.slot)
	agent.interrupt_actions()
	agent.pilot = _still
	_pilot.busy = true
	_deal()


## Larga o rádio. Não custa nada, e a contagem segue.
func drop() -> void:
	if _pilot:
		_pilot.busy = false
	if is_instance_valid(operator) and operator.pilot == _still:
		operator.pilot = _pilot
	operator = null
	_pilot = null
	game = null
	result_left = 0


## O resultado de uma rodada: acerto adianta o herói, erro atrasa.
func score(hit: bool) -> void:
	var change: int = -_rules.hit_frames if hit else _rules.miss_frames
	left = clampi(left + change, 1, total)
	_show(change)


func _physics_process(_delta: float) -> void:
	if state != State.WAITING:
		return
	if not _is_on_duty():
		drop()
		return
	if director.squad.members.all(_cannot_call):
		_lose_signal()
		return
	var speaker: AgentCube = caller()
	if speaker:
		speaker.on_radio = true
	_play(speaker)
	_send_horde()
	if speaker == null:
		return
	_gesture_left -= 1
	if _gesture_left <= 0:
		_gesture_left = GESTURE_EVERY
		speaker.gestured.emit(AgentGesture.CALL)
	left -= 1
	if left <= 0:
		_arrive()


## O andar ainda está em curso; no elevador e no fim, ninguém chama ninguém.
func _is_on_duty() -> bool:
	return director.stage in [BunkerDirector.Stage.EXPLORE, BunkerDirector.Stage.GATE]


func _cannot_call(agent: AgentCube) -> bool:
	return agent.number() != CALLER or director.squad.is_lost(agent)


func _play(speaker: AgentCube) -> void:
	result_left = maxi(result_left - 1, 0)
	if operator and (operator != speaker or not operator.is_player):
		drop()
	if operator == null:
		if speaker and not director.squad.party.is_driven(speaker):
			_ally_left -= 1
			if _ally_left <= 0:
				_ally_left = _rules.ally_every
				score(true)
		return
	operator.idle.act()
	if _pilot.just_pressed(&"ability"):
		_pilot.spend(&"ability")
		drop()
		return
	if result_left > 0:
		return
	if game == null:
		_deal()
	match game.step(_pilot):
		RadioGame.HIT:
			score(true)
		RadioGame.MISS:
			score(false)


## Sorteia outro jogo, nunca o mesmo duas vezes seguidas.
func _deal() -> void:
	if _games.is_empty():
		_games = [TuneGame.new(), CodeGame.new(), WireGame.new()]
		_games.append_array([PulseGame.new(), SwitchGame.new(), AntennaGame.new()])
	var pick: int = _rng.randi_range(0, _games.size() - 1)
	if pick == _last:
		pick = (pick + 1) % _games.size()
	_last = pick
	game = _games[pick]
	game.begin(_rng)


func _show(change: int) -> void:
	result = change
	result_left = _rules.result_frames
	game = null
	played.emit(change)


## Apanhou no meio da rodada: ela se perde, sem mexer no tempo.
func _on_hurt(_hit: AttackData, _dir: Vector3, _point: Vector3, agent: AgentCube) -> void:
	if agent == operator and game:
		_show(0)


func _send_horde() -> void:
	_wave_left -= 1
	if _wave_left > 0:
		return
	_wave_left = _rules.horde_every
	_horde = _horde.filter(func(e: Variant) -> bool: return is_instance_valid(e) and e.is_alive())
	var count: int = _rules.horde_first + _wave * _rules.horde_step
	count = mini(count, _rules.horde_limit - _horde.size())
	_wave += 1
	if count > 0:
		_horde.append_array(director.send_horde(count, _rules.horde_letters))


func _arrive() -> void:
	_hang_up()
	state = State.HERE
	hero = data.script_path.new() as Hero
	hero.setup(director, data)
	hero.position = director.hero_spot()
	add_child(hero)
	hero.scorned.connect(HeroGrudge.offend.bind(data))
	hero.left_us.connect(_on_left)
	arrived.emit(data)


func _on_left() -> void:
	state = State.SPENT
	hero = null


func _hang_up() -> void:
	drop()
	for agent: AgentCube in director.squad.members:
		agent.on_radio = false


func _lose_signal() -> void:
	_hang_up()
	state = State.SPENT
	director.announced.emit("SINAL PERDIDO")


func _on_picked(index: int, agent: AgentCube) -> void:
	if index == PaperScreen.NONE or state != State.FREE:
		return
	call_hero(HeroBook.load_heroes()[index])
	if agent.is_player:
		take(agent)


## O herói não desce de elevador com a equipe. A chamada que ainda não chegou continua valendo.
func _on_floor(_map: FloorMap) -> void:
	if is_instance_valid(hero):
		hero.queue_free()
	if state == State.HERE:
		_on_left()
