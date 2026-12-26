class_name SquadHands
extends Node
## A mão de cada pessoa da equipe: uma por jogador, sempre com o agente que ele controla agora.

var _squad: Squad
var _hands: Dictionary[Pilot, Interactor] = {}


func setup(squad: Squad) -> void:
	_squad = squad
	name = "Hands"


func _ready() -> void:
	# Antes das próprias mãos, que correm antes dos agentes.
	process_physics_priority = -2


## A mão de quem controla este agente; nula se ele é da IA.
func of(agent: AgentCube) -> Interactor:
	for hand: Interactor in _hands.values():
		if hand.agent == agent:
			return hand
	return null


func _physics_process(_delta: float) -> void:
	var seats: Dictionary[Pilot, AgentCube] = {Pilot.main(): _squad.player}
	for pilot: Pilot in Party.guests:
		if _squad.party.agent_of(pilot):
			seats[pilot] = _squad.party.agent_of(pilot)
	for pilot: Pilot in _hands.keys():
		if not seats.has(pilot):
			_hands[pilot].queue_free()
			_hands.erase(pilot)
	for pilot: Pilot in seats:
		if _hands.has(pilot):
			_hands[pilot].agent = seats[pilot]
		else:
			_hands[pilot] = Interactor.watch(self, seats[pilot])
