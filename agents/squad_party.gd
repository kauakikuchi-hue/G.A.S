class_name SquadParty
extends Node
## Co-op na mesma tela: START num controle entra e assume um agente da IA; START de novo sai e
## devolve o agente a ela. A câmera abre para mostrar todos, e ninguém se afasta demais.

## Quadros vendo a própria queda antes de assumir outro.
const FALL_FRAMES: int = 40
## Até onde um convidado se afasta de quem é dono da tela.
const LEASH: float = 12.0
## Mais longe que isto (porta que fechou, buraco no caminho), ele volta para perto.
const LOST: float = 19.0

var _squad: Squad
var _agents: Dictionary[Pilot, AgentCube] = {}
var _down_for: Dictionary[Pilot, int] = {}


func setup(squad: Squad) -> void:
	_squad = squad
	name = "Party"


func _ready() -> void:
	# Primeiro quem escolheu: os outros ficam com o que sobra.
	for pilot: Pilot in Party.guests:
		take(pilot, _wished(pilot))
	for pilot: Pilot in Party.guests:
		if agent_of(pilot) == null:
			_seat(pilot)


func _exit_tree() -> void:
	_show_everyone([])


func _input(event: InputEvent) -> void:
	Party.notice(event)
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button == null or not button.pressed or button.button_index != JOY_BUTTON_START:
		return
	if not _squad.player.is_player or Party.is_main_pad(button.device):
		return
	var known: Pilot = Party.by_device(button.device)
	if known:
		drop(known)
		return
	var pilot: Pilot = Party.join(button.device)
	if pilot:
		SelectCorner.call_in(self, pilot, _squad.player, _is_open)


## O convidado sai de vez e a IA volta a jogar pelo agente dele.
func drop(pilot: Pilot) -> void:
	_release(pilot)
	_agents.erase(pilot)
	Party.leave(pilot)


## Chamado quando alguém entra com a missão já aberta.
func welcome(pilot: Pilot) -> void:
	_seat(pilot)


## Se uma pessoa joga com este agente (na tela ou na rede).
func is_driven(agent: AgentCube) -> bool:
	return agent == _squad.player or agent.is_player


## Todos os agentes de pé que uma pessoa controla.
func people() -> Array[AgentCube]:
	return _squad.standing().filter(is_driven)


func agent_of(pilot: Pilot) -> AgentCube:
	return _agents.get(pilot)


## Assume este agente. Falso se ele está no chão ou outra pessoa já joga com ele.
func take(pilot: Pilot, agent: AgentCube) -> bool:
	if agent == null or agent.is_down() or agent == _squad.player or agent.is_player:
		return false
	_release(pilot)
	agent.shot.cancel()
	agent.move_intent = Vector3.ZERO
	(agent.get_node("Aim") as AgentAim).forced_direction = Vector3.ZERO
	(agent.get_node("Aim") as AgentAim).uses_pointer = false
	agent.pilot = pilot
	agent.is_player = true
	_agents[pilot] = agent
	_down_for[pilot] = 0
	_squad.view_changed.emit(viewed())
	return true


func take_next(pilot: Pilot) -> bool:
	var from: int = agent_of(pilot).number() if agent_of(pilot) else _squad.player.number()
	for step: int in range(1, Squad.SIZE):
		var wanted: int = (from - 1 + step) % Squad.SIZE + 1
		for agent: AgentCube in _squad.members:
			if agent.number() == wanted and take(pilot, agent):
				return true
	return false


func _seat(pilot: Pilot) -> void:
	if not take(pilot, _wished(pilot)) and not take_next(pilot):
		_agents.erase(pilot)


## O agente com o número que ele escolheu; nulo se não escolheu.
func _wished(pilot: Pilot) -> AgentCube:
	return _numbered(Party.wishes.get(pilot.slot, 0))


func _numbered(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


## Se quem entra agora pode assumir este número: de pé e com a IA.
func _is_open(number: int) -> bool:
	var agent: AgentCube = _numbered(number)
	return agent != null and not agent.is_down() and not is_driven(agent)


func _release(pilot: Pilot) -> void:
	var agent: AgentCube = agent_of(pilot)
	if agent == null:
		return
	agent.shot.cancel()
	agent.pilot = Pilot.main()
	agent.is_player = false


func _physics_process(_delta: float) -> void:
	for pilot: Pilot in Party.guests:
		var agent: AgentCube = agent_of(pilot)
		if pilot in Party.choosing:
			continue
		if agent == null:
			_seat(pilot)
			continue
		_down_for[pilot] = _down_for[pilot] + 1 if agent.is_down() else 0
		if _down_for[pilot] >= FALL_FRAMES:
			take_next(pilot)
		elif pilot.just_pressed(&"next_member"):
			take_next(pilot)
		elif not _take_chosen(pilot):
			_keep_near(agent)
	_show_everyone(_standing())


## No online cada um tem teclado: o número escolhe direto.
func _take_chosen(pilot: Pilot) -> bool:
	if pilot.busy:
		return false
	for number: int in range(1, Squad.SIZE + 1):
		if not pilot.just_pressed(StringName("member_%d" % number)):
			continue
		for agent: AgentCube in _squad.members:
			if agent.number() == number:
				return take(pilot, agent)
	return false


## O agente de quem está nesta tela: no online, cada máquina mostra o seu.
func viewed() -> AgentCube:
	for pilot: Pilot in _agents:
		if pilot.slot == Online.my_slot():
			return _agents[pilot]
	return _squad.player


## O dono da tela puxa a sala: o convidado não passa do limite, e volta se ficou para trás.
func _keep_near(agent: AgentCube) -> void:
	var to: Vector3 = agent.global_position - _squad.player.global_position
	to.y = 0.0
	agent.leash = to.normalized() if to.length() > LEASH else Vector3.ZERO
	if to.length() > LOST and not agent.is_down():
		agent.global_position = _squad.player.global_position + Vector3(0.6, 0.0, 0.6)


func _standing() -> Array[Node3D]:
	var up: Array[Node3D] = []
	for pilot: Pilot in _agents:
		if not _agents[pilot].is_down():
			up.append(_agents[pilot])
	return up


func _show_everyone(others: Array[Node3D]) -> void:
	if not is_instance_valid(_squad.player) or _squad.player.camera == null:
		return
	if Online.on():
		_squad.player.camera.viewed = viewed()
		return
	# Quando a câmera mostra o herói ou a kill cam, o grupo não a puxa.
	if _squad.player.camera.is_following(_squad.player):
		_squad.player.camera.companions = others
