class_name SquadControl
extends Node
## Quem o jogador controla: troca por número ou em sequência, a qualquer momento. Se o
## controlado cai, o controle passa para outro que ainda está de pé.

## Quadros vendo a própria queda antes de assumir outro.
const FALL_FRAMES: int = 40

var _squad: Squad
var _down_for: int = 0


func setup(squad: Squad) -> void:
	_squad = squad
	name = "Control"


## Assume este agente. Falso se ele está no chão ou já é o controlado.
func take(agent: AgentCube) -> bool:
	var old: AgentCube = _squad.player
	if agent == null or agent == old or agent.is_down() or agent.is_player:
		return false
	_down_for = 0
	old.shot.cancel()
	agent.shot.cancel()
	agent.move_intent = Vector3.ZERO
	var aim: AgentAim = agent.get_node("Aim")
	aim.forced_direction = Vector3.ZERO
	aim.uses_pointer = (old.get_node("Aim") as AgentAim).uses_pointer
	agent.camera = old.camera
	old.camera = null
	agent.is_player = old.is_player
	old.is_player = false
	if agent.camera:
		agent.camera.follow(agent)
	_squad.change_player(agent)
	return true


func take_number(number: int) -> bool:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return take(agent)
	return false


## O próximo número de pé, em volta.
func take_next() -> bool:
	for step: int in range(1, Squad.SIZE):
		if take_number((_squad.player.number() - 1 + step) % Squad.SIZE + 1):
			return true
	return false


## Se o controlado está no chão, assume já o mais perto. O 5 fica por último, para seguir
## livre e levantar os outros.
func leave_fallen() -> void:
	if not _squad.player.is_down():
		return
	var best: AgentCube = null
	var here: Vector3 = _squad.player.global_position
	for agent: AgentCube in _squad.standing():
		if agent.number() == Squad.MEDIC or agent.is_player:
			continue
		var dist: float = here.distance_to(agent.global_position)
		if best == null or dist < here.distance_to(best.global_position):
			best = agent
	take(best if best else _squad.medic())


func _physics_process(_delta: float) -> void:
	_down_for = _down_for + 1 if _squad.player.is_down() else 0
	if _down_for >= FALL_FRAMES:
		leave_fallen()
	if not _squad.player.is_player:
		return
	if Pilot.main().just_pressed(&"next_member"):
		take_next()
	if Pilot.main().busy:
		return
	for number: int in range(1, Squad.SIZE + 1):
		if Pilot.main().just_pressed(StringName("member_%d" % number)):
			take_number(number)
