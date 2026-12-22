class_name LobbyParty
extends Node3D
## Os convidados no clube: cada um com o seu agente andando junto. Aqui ninguém luta.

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
	_sync()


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
		Party.join(button.device)


func _physics_process(_delta: float) -> void:
	_sync()


func _sync() -> void:
	for pilot: Pilot in _bodies.keys():
		if pilot not in Party.guests:
			_bodies[pilot].queue_free()
			_bodies.erase(pilot)
	for pilot: Pilot in Party.guests:
		if not _bodies.has(pilot):
			_bodies[pilot] = _spawn(pilot)


func _spawn(pilot: Pilot) -> AgentCube:
	var body: AgentCube = AGENT.instantiate()
	body.pilot = pilot
	body.is_player = true
	body.tag = "%d%s" % [_free_number(), _host.tag.right(1)]
	var side: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, pilot.slot * TAU / Party.MAX_GUESTS)
	body.position = to_local(_host.global_position + side * GAP)
	add_child(body)
	Lobby.disarm(body)
	body.add_collision_exception_with(_host)
	_host.add_collision_exception_with(body)
	if Online.my_slot() == pilot.slot and _host.camera:
		_host.camera.viewed = body
	return body


func _free_number() -> int:
	var taken: Array[int] = [_host.number()]
	for pilot: Pilot in _bodies:
		taken.append(_bodies[pilot].number())
	for number: int in range(1, Squad.SIZE + 1):
		if number not in taken:
			return number
	return 1
