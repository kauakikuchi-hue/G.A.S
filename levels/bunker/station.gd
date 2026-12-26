class_name Station
extends WorkObject
## Um trabalho da missão, feito num objeto da sala. Com número, só aquele agente sabe fazer: a IA
## dele vai sozinha quando uma pessoa chega perto, e a pessoa aperta o botão uma vez. O trabalho
## anda enquanto alguém fica ali e volta aos poucos sem ninguém. Se o número certo está no chão,
## qualquer um faz, bem mais devagar.

signal done

## A IA trabalha a esta distância do lugar.
const RADIUS: float = 1.1
const SLOW: float = 0.3
const DECAY: float = 0.5

## 0 = qualquer pessoa.
var number: int = 0
var hold_frames: float = 90.0
## Falso = o objeto está na sala, mas ainda não serve para nada.
var enabled: bool = true
## Verdadeiro = quem está nele fica a postos, mas o trabalho nem anda nem volta.
var paused: bool = false
var spot: WorkSpot = WorkSpot.new()
## Os botões do objeto: um só, ou um para cada lugar da mesa.
var buttons: Array[InteractSpot] = [spot]
var plate: WorkSign

var _squad: Squad
## Quem está trabalhando neste quadro.
var _hands: Array[AgentCube] = []
var _hold: float = 0.0
var _busy: bool = false
var _finished: bool = false
var _calling: bool = false
## Para onde a IA foi chamada.
var _called_at: Vector3 = Vector3.INF


func setup(squad: Squad, new_kind: WorkKind) -> Station:
	_squad = squad
	furnish(new_kind)
	number = kind.number
	hold_frames = kind.frames
	spot.station = self
	spot.title = kind.title
	spot.for_guests = true
	spot.objects = [prop] as Array[Node3D]
	spot.used.connect(start)
	add_child(spot)
	plate = WorkSign.make(number)
	add_child(plate)
	return self


func stand(room: Node3D, where: WorkPlace) -> void:
	super(room, where)
	spot.global_position = place.spot()
	raise_plate()


## Põe a placa em cima do que acende. Quem monta parte do objeto por fora chama depois de montar.
func raise_plate() -> void:
	var box: AABB = InteractGlow.box_of(spot.objects, true)
	var top: Vector3 = spot.global_position + Vector3.UP
	if box.has_surface():
		top = box.get_center()
		top.y = box.end.y
	plate.global_position = top + Vector3.UP * WorkSign.LIFT


func _exit_tree() -> void:
	super()
	_call(false)


## De 0 a 1. O trabalho que nunca acaba vale 1 enquanto alguém está nele.
func progress() -> float:
	if hold_frames <= 0.0:
		return float(_busy)
	return minf(_hold / hold_frames, 1.0)


func is_open() -> bool:
	return enabled and not _finished


func is_finished() -> bool:
	return _finished


## Se alguém trabalha nele agora.
func is_busy() -> bool:
	return _busy


func restart() -> void:
	_finished = false
	_hold = 0.0
	_hands.clear()


## Se apertar o botão aqui serve para este agente.
func can_start(agent: AgentCube) -> bool:
	return is_open() and agent not in _hands and _skill(agent) > 0.0


## A pessoa apertou o botão.
func start(agent: AgentCube) -> void:
	if can_start(agent):
		_hands.append(agent)


func _physics_process(_delta: float) -> void:
	_busy = false
	if is_open():
		_work()
	else:
		_hands.clear()
	_call(is_open() and _needs_help())
	if hold_frames > 0.0 and _hold >= hold_frames and not _finished:
		_finish()
	var lit: bool = buttons.any(func(button: InteractSpot) -> bool: return button.is_lit())
	plate.set_shown(is_open() and not lit)
	plate.show_part(progress())
	if not _finished:
		prop.show_work(progress() if enabled else 0.0, _busy)


## Um quadro de trabalho.
func _work() -> void:
	_hands = _squad.standing().filter(_is_at_work)
	var best: float = 0.0
	for agent: AgentCube in _hands:
		if not agent.is_dodging():
			agent.idle.act()
			best = maxf(best, _skill(agent))
	_busy = best > 0.0
	if not paused:
		_hold = maxf(_hold + (best if _busy else -DECAY), 0.0)


func _finish() -> void:
	_finished = true
	_busy = false
	_hands.clear()
	_call(false)
	prop.finish()
	done.emit()


## A IA trabalha só de chegar. A pessoa, depois de apertar e enquanto não se afasta; quem ela
## passa a controlar no meio do trabalho segue nele.
func _is_at_work(agent: AgentCube) -> bool:
	if _skill(agent) <= 0.0:
		return false
	if _squad.party.is_driven(agent):
		var reach: float = Interactor.SETTINGS.reach + Interactor.SETTINGS.slack
		return agent in _hands and _away(agent) <= reach
	return number > 0 and _away(agent) <= RADIUS


## De 0, não sabe fazer, a 1.
func _skill(agent: AgentCube) -> float:
	if number == 0 or agent.number() == number:
		return 1.0
	return 0.0 if _is_standing(number) else SLOW


func _needs_help() -> bool:
	var people: Array[AgentCube] = _squad.party.people()
	if number == 0 or people.any(func(a: AgentCube) -> bool: return a.number() == number):
		return false
	var near: Callable = func(a: AgentCube) -> bool: return _away(a) <= kind.call_distance
	return _is_standing(number) and people.any(near)


func _is_standing(who: int) -> bool:
	return _squad.standing().any(func(a: AgentCube) -> bool: return a.number() == who)


func _call(on: bool) -> void:
	if on:
		_called_at = spot.global_position
		_squad.duties[number] = _called_at
	elif _calling and _squad.duties.get(number, Vector3.INF) == _called_at:
		_squad.duties.erase(number)
	_calling = on


func _away(agent: AgentCube) -> float:
	var to: Vector3 = agent.global_position - spot.global_position
	return Vector2(to.x, to.z).length()
