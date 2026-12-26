class_name Undertaker
extends Node
## O coveiro da equipe: anota do que cada um caiu, abre a ficha de quem se perdeu e faz valer o
## Memorial, que levanta sozinho o primeiro caído da missão. Enquanto o Memorial segura alguém, a
## queda dele não é definitiva nem acaba a missão, mesmo com todos no chão.

## Quem o Memorial está levantando; nulo se ninguém.
var held: AgentCube

var _squad: Squad
var _left: int = 0
var _causes: Dictionary[AgentCube, String] = {}
var _filed: Array[AgentCube] = []


func setup(squad: Squad) -> Undertaker:
	_squad = squad
	name = "Undertaker"
	return self


func _ready() -> void:
	for agent: AgentCube in _squad.members:
		agent.damageable.damaged.connect(_note.bind(agent))
		agent.finished_off.connect(_note_execution.bind(agent))


## Do que este agente caiu.
func cause(agent: AgentCube) -> String:
	return _causes.get(agent, Casualties.DATA.word_unknown)


## Abre a ficha deste morto, uma vez só. O recruta que entra no lugar dele na missão tem a sua.
func bury(agent: AgentCube) -> void:
	if agent in _filed:
		return
	_filed.append(agent)
	Casualties.file(agent, cause(agent))


## Entrou outro no lugar: a próxima queda deste corpo é de outra pessoa.
func welcome(agent: AgentCube) -> void:
	_filed.erase(agent)
	_causes.erase(agent)


## Alguém caiu: se o Memorial ainda deve uma, é dele. No mesmo quadro, só o primeiro.
func catch(agent: AgentCube) -> void:
	if held or not Casualties.vigil:
		return
	held = agent
	_squad.clock_of(agent).promised = true
	_left = Casualties.DATA.rise_frames
	MemorialTag.hang_over(agent, _left)


func holds_medic() -> bool:
	return held != null and held.number() == Squad.MEDIC


## Disto nem o Memorial levanta alguém: a vigília acaba e quem ele segurava fica.
func let_go() -> void:
	Casualties.vigil = false
	if held:
		_squad.clock_of(held).promised = false
		held = null


func _physics_process(_delta: float) -> void:
	if held == null:
		return
	if not held.is_down():
		# O 5 chegou antes: a vez do Memorial fica para a próxima queda.
		_squad.clock_of(held).promised = false
		held = null
		return
	_left -= 1
	if _left > 0:
		return
	var agent: AgentCube = held
	held = null
	Casualties.vigil = false
	_squad.clock_of(agent).replace()
	agent.get_up(Casualties.DATA.rise_health)


func _note(attack: AttackData, _dir: Vector3, _point: Vector3, agent: AgentCube) -> void:
	var by: Node3D = agent.damageable.last_attacker
	_causes[agent] = Casualties.word(attack, by, agent)


func _note_execution(agent: AgentCube) -> void:
	if agent != held:
		_causes[agent] = Casualties.DATA.word_executed
