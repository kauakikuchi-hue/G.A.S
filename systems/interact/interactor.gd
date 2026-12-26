class_name Interactor
extends Node
## A mão de um jogador fora do combate: escolhe o objeto mais perto, acende, mostra o botão e
## avisa o objeto quando o jogador aperta. No online a escolha corre igual em todas as máquinas;
## só o desenho fica na de quem joga.

## A mesma tecla da mecânica do número (E, ou Y no controle). Com um objeto aceso, ela é dele.
const ACTION: StringName = &"ability"
const SETTINGS: InteractSettings = preload("res://data/interact.tres")

## De quem é a mão; na missão muda quando o jogador troca de agente.
var agent: AgentCube:
	set(value):
		if value != agent:
			_hold(null)
			agent = value
## O objeto ao alcance; nulo se não há nenhum.
var spot: InteractSpot
var prompt: InteractPrompt

var _tapped: bool = false


## Passa a cuidar deste agente nesta cena. Sai sozinho quando o agente sai.
static func watch(map: Node, whose: AgentCube) -> Interactor:
	var hand: Interactor = Interactor.new()
	hand.agent = whose
	map.add_child(hand)
	return hand


## O mais perto que está ao alcance. O que já está aceso tem uma folga, para não piscar.
static func pick(
	at: Vector3, spots: Array[InteractSpot], held: InteractSpot, settings: InteractSettings
) -> InteractSpot:
	var best: InteractSpot = null
	var best_far: float = INF
	for other: InteractSpot in spots:
		var to: Vector3 = other.global_position - at
		var far: float = Vector2(to.x, to.z).length()
		if other == held:
			far -= settings.slack
		var reach: float = other.reach if other.reach > 0.0 else settings.reach
		if far <= reach and far < best_far:
			best = other
			best_far = far
	return best


func _ready() -> void:
	# Antes dos agentes: o aperto que usou um objeto não chega à habilidade deles.
	process_physics_priority = -1
	prompt = InteractPrompt.new()
	prompt.tapped.connect(tap)
	add_child(prompt)


func _exit_tree() -> void:
	_hold(null)


func _physics_process(_delta: float) -> void:
	if not is_instance_valid(agent):
		queue_free()
		return
	if not is_instance_valid(spot):
		spot = null
	_hold(pick(agent.global_position, _choices(), spot, SETTINGS))
	var asked: bool = _tapped or agent.pilot.just_pressed(ACTION)
	if _tapped:
		# O clique no botão não é um soco.
		agent.pilot.spend(&"attack")
	_tapped = false
	if asked and spot:
		agent.pilot.spend(ACTION)
		if not spot.refusal.is_empty():
			if _is_here():
				Sfx.once(self, &"code_bad", -14.0)
			return
		var chosen: InteractSpot = spot
		# Apaga antes: a tela que abre para o jogo e o objeto ficaria aceso atrás dela.
		_hold(null)
		chosen.used.emit(agent)


## O clique ou o toque no próprio botão. No online ele viaja como comando e volta para todos.
func tap() -> void:
	if Online.on():
		Online.tap(ACTION)
	else:
		_tapped = true


func _choices() -> Array[InteractSpot]:
	var found: Array[InteractSpot] = []
	if not agent.can_process() or agent.is_down():
		return found
	for node: Node in get_tree().get_nodes_in_group(InteractSpot.GROUP):
		var other: InteractSpot = node as InteractSpot
		if other and other.serves(agent):
			found.append(other)
	return found


func _hold(next: InteractSpot) -> void:
	if next == spot:
		return
	if is_instance_valid(spot):
		spot.light(false)
	spot = next
	if spot and _is_here():
		spot.light(true)
	if is_instance_valid(prompt):
		prompt.show_for(spot if _is_here() else null, _on_pad())


## Se quem manda neste agente joga nesta máquina.
func _is_here() -> bool:
	if not is_instance_valid(agent):
		return false
	return not Online.on() or agent.pilot.slot == Online.my_slot()


## Convidado na mesma tela joga sempre no controle.
func _on_pad() -> bool:
	return is_instance_valid(agent) and agent.pilot.device != Pilot.NO_DEVICE
