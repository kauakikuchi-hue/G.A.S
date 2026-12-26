class_name ReactionOffer
extends Node
## O CORPO REAGIU: caiu o capanga, e cada pessoa, uma de cada vez, escolhe uma reação para o poder
## do agente que controla.

const CHOICES: int = 3
## Respiro depois da queda do capanga, e entre uma pessoa e outra.
const BREATH_FRAMES: int = 80
const NEXT_FRAMES: int = 12
## Quem está caído escolhe quando assumir alguém de pé; passado isto, perde a vez.
const PATIENCE_FRAMES: int = 900
const TITLE: String = "O CORPO REAGIU"
const STAMP: String = "SINTOMA"

var _director: BunkerDirector
var _rng: RandomNumberGenerator
var _queue: Array[Pilot] = []
var _wait: int = BREATH_FRAMES
var _patience: int = PATIENCE_FRAMES
var _screen: PaperScreen


## Depois da queda de um capanga. O dono da partida escolhe primeiro; depois, por lugar.
static func start(director: BunkerDirector) -> ReactionOffer:
	var offer: ReactionOffer = ReactionOffer.new()
	offer.name = "ReactionOffer"
	offer._director = director
	offer._rng = SimClock.dice()
	offer._queue.append(Pilot.main())
	var guests: Array[Pilot] = Party.guests.duplicate()
	guests.sort_custom(func(a: Pilot, b: Pilot) -> bool: return a.slot < b.slot)
	offer._queue.append_array(guests)
	director.add_child(offer)
	return offer


## As próprias do poder que ainda faltam e, no que sobrar, gerais sorteadas.
static func options(state: GasState, rng: RandomNumberGenerator) -> Array[GasReaction]:
	var own: Array[GasReaction] = []
	var general: Array[GasReaction] = []
	for reaction: GasReaction in GasReaction.all():
		if state.has_reaction(reaction.id) or not reaction.suits(state.power):
			continue
		if reaction.power:
			own.append(reaction)
		else:
			general.append(reaction)
	while own.size() < CHOICES and not general.is_empty():
		own.append(general.pop_at(rng.randi_range(0, general.size() - 1)))
	return own


func _physics_process(_delta: float) -> void:
	if _is_over():
		queue_free()
		return
	if is_instance_valid(_screen):
		return
	_wait -= 1
	if _wait > 0 or ShopScreen.is_open:
		return
	var pilot: Pilot = _queue[0]
	if pilot.is_guest() and pilot not in Party.guests:
		_next()
		return
	var agent: AgentCube = _agent_of(pilot)
	if agent == null or agent.is_down():
		_patience -= 1
		if _patience <= 0:
			_next()
		return
	_ask(pilot, agent)


## Ninguém mais para escolher, a missão acabou ou a equipe já desceu para o andar do vilão.
func _is_over() -> bool:
	return (
		_queue.is_empty()
		or _director.stage == BunkerDirector.Stage.LEAVING
		or _director.data_now().gate == "heroi"
		or _director.squad.standing().is_empty()
	)


func _agent_of(pilot: Pilot) -> AgentCube:
	var squad: Squad = _director.squad
	return squad.party.agent_of(pilot) if pilot.is_guest() else squad.player


func _ask(pilot: Pilot, agent: AgentCube) -> void:
	var state: GasState = agent.gas.state
	var found: Array[GasReaction] = options(state, _rng)
	if found.is_empty():
		_next()
		return
	# O papel diz o nome do poder: daqui em diante ele é conhecido.
	state.revealed = true
	var papers: Array[Paper] = []
	for one: GasReaction in found:
		var paper: Paper = Paper.make(one.title.to_upper(), one.effect, "", one.id)
		paper.headed(one.power.display_name if one.power else "Qualquer gás")
		papers.append(paper.stamped(STAMP))
	var note: String = "%s, %s" % [agent.tag, state.power.display_name]
	_screen = PaperScreen.open(self, TITLE, papers, note, pilot)
	_screen.picked.connect(_on_picked.bind(state, found))


func _on_picked(index: int, state: GasState, found: Array[GasReaction]) -> void:
	if index >= 0:
		state.add_reaction(found[index])
	_screen = null
	_next()


func _next() -> void:
	_queue.pop_front()
	_wait = NEXT_FRAMES
	_patience = PATIENCE_FRAMES
