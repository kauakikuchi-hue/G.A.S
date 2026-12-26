class_name LobbyParty
extends Node3D
## Os convidados na base: cada um com o seu agente andando junto. Aqui ninguém luta. Na mesma tela
## valem os limites da missão (`SquadParty`); pela rede cada um tem a sua câmera e anda por conta.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GAP: float = 1.3

var _host: AgentCube
var _bodies: Dictionary[Pilot, AgentCube] = {}


func setup(host: AgentCube) -> LobbyParty:
	_host = host
	name = "Party"
	return self


func body_of(pilot: Pilot) -> AgentCube:
	return _bodies.get(pilot)


func _ready() -> void:
	var fresh: bool = Party.guests.any(
		func(pilot: Pilot) -> bool: return not Party.wishes.has(pilot.slot)
	)
	_sync()
	if fresh and Online.on():
		_ask_who_goes.call_deferred()


func _input(event: InputEvent) -> void:
	Party.notice(event)
	var button: InputEventJoypadButton = event as InputEventJoypadButton
	if button == null or not button.pressed or button.button_index != JOY_BUTTON_START:
		return
	if Party.is_main_pad(button.device):
		return
	var known: Pilot = Party.by_device(button.device)
	if known:
		Party.leave(known)
	else:
		_call_in(Party.join(button.device))


func _physics_process(_delta: float) -> void:
	_sync()
	_keep_together()


func _sync() -> void:
	for pilot: Pilot in _bodies.keys():
		if pilot not in Party.guests:
			_bodies[pilot].queue_free()
			_bodies.erase(pilot)
	var taken: Array[int] = [_host.number()]
	for pilot: Pilot in Party.guests:
		if pilot in Party.choosing:
			continue
		var number: int = Party.number_for(pilot, taken)
		taken.append(number)
		if not _bodies.has(pilot):
			_bodies[pilot] = _spawn(pilot, number)
			Party.wishes[pilot.slot] = Party.wishes.get(pilot.slot, number)
		var tag: String = "%d%s" % [number, _host.tag.right(1)]
		if _bodies[pilot].tag != tag:
			_bodies[pilot].become(tag)


## Gente nova na sala: todos escolhem juntos, antes de andar pela base.
func _ask_who_goes() -> void:
	if get_tree().current_scene == get_parent():
		SelectScreen.open(get_parent(), _host)


## Entrou com a base já aberta: escolhe no canto, sem parar ninguém.
func _call_in(pilot: Pilot) -> void:
	if pilot:
		SelectCorner.call_in(self, pilot, _host, _is_open)


func _is_open(number: int) -> bool:
	if number == _host.number():
		return false
	return not _bodies.values().any(func(body: AgentCube) -> bool: return body.number() == number)


## Quem divide a tela com o dono dela não some: a câmera abre para os dois, o convidado não passa
## do limite e, se ficou para trás, volta para cima do dono, onde com certeza há chão livre.
func _keep_together() -> void:
	var close: Array[Node3D] = []
	for pilot: Pilot in _bodies:
		if pilot.device == Pilot.NO_DEVICE:
			continue
		var body: AgentCube = _bodies[pilot]
		var to: Vector3 = body.global_position - _host.global_position
		to.y = 0.0
		body.leash = to.normalized() if to.length() > SquadParty.LEASH else Vector3.ZERO
		if to.length() > SquadParty.LOST:
			body.global_position = _host.global_position
		close.append(body)
	if _host.camera:
		_host.camera.companions = close


func _spawn(pilot: Pilot, number: int) -> AgentCube:
	var body: AgentCube = AGENT.instantiate()
	body.pilot = pilot
	body.is_player = true
	body.tag = "%d%s" % [number, _host.tag.right(1)]
	body.position = to_local(_host.global_position)
	add_child(body)
	Lobby.disarm(body)
	body.add_collision_exception_with(_host)
	_host.add_collision_exception_with(body)
	# Sai de cima do dono até onde der: ao lado de uma parede, para nela.
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, pilot.slot * TAU / Party.MAX_GUESTS)
	body.move_and_collide(side * GAP)
	Interactor.watch(self, body)
	if Online.my_slot() == pilot.slot and _host.camera:
		_host.camera.viewed = body
	return body
