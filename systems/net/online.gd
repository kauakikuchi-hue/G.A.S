class_name Online
extends Node
## A partida pela internet. Um hospeda e os outros entram com o código da sala. Todas as
## máquinas jogam os mesmos comandos nos mesmos quadros; o host decide quem entra, quem sai e,
## se alguma máquina divergir, manda todas recomeçarem o andar com os dados dele.

signal changed

enum State { OFF, HOST, JOINING, WAITING, GUEST }
enum Kind { HELLO, START, INPUT, BUNDLE, CHECK, FULL }

const VERSION: String = "gas-12"
const PORT: int = 24680
const MAX_GUESTS: int = 4
const CHECK_EVERY: int = 30
## Quanto o jogo espera um comando que não chega, em milissegundos.
const PATIENCE: int = 5000
const RESEND: int = 15
const JOIN_PATIENCE: int = 8000
const TICK_MS: float = 1000.0 / 60.0

static var live: Online

var state: State = State.OFF
## Lugar desta máquina: 0 é o host.
var slot: int = 0
var tick: int = 0
## Recado curto para o menu ("a sala fechou").
var notice: String = ""
var internet_code: String = ""

var _peer: ENetMultiplayerPeer
var _port: int = PORT
var _door: RouterDoor
var _step: Lockstep
var _playing: bool = false
var _epoch: int = 0
var _seed: int = 0
## Host: lugar de cada ligação, e quem espera a equipe voltar ao clube.
var _slot_of: Dictionary[int, int] = {}
var _waiting: Array[int] = []
## Até onde o outro lado confirmou ter recebido.
var _acked: Dictionary[int, int] = {}
var _start: Dictionary = {}
var _next_scene: String = ""
var _pointer: bool = false
var _taps: int = 0
var _checks: Dictionary[int, int] = {}
var _their_checks: Dictionary[int, int] = {}
var _join_since: int = 0


## Se há partida online correndo.
static func on() -> bool:
	return is_instance_valid(live) and live._playing


static func my_slot() -> int:
	return live.slot if on() else 0


static func hub(tree: SceneTree) -> Online:
	if not is_instance_valid(live):
		live = Online.new()
		live.name = "Online"
		tree.root.add_child(live)
	return live


## Um toque na tela que vale como apertar esta ação.
static func tap(action: StringName) -> void:
	if on():
		live._taps |= 1 << Pilot.ACTIONS.find(action)


## A escolha pronta da tela de compras. A última vale, mesmo que a anterior ainda não tenha saído.
static func pick(code: int) -> void:
	if not on():
		return
	live._taps &= ~ShopScreen.pick_mask()
	for action: StringName in ShopCode.actions(code):
		tap(action)


## Troca de mapa no online: todas as máquinas montam a cena no começo do próximo quadro.
static func change_scene(path: String) -> void:
	live._next_scene = path


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_physics_priority = -1000


func _exit_tree() -> void:
	_close()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_close()


## Abre a sala. Com `internet`, pede ao roteador para deixar gente de fora entrar.
func host(internet: bool, port: int = PORT) -> bool:
	leave()
	_peer = ENetMultiplayerPeer.new()
	_port = port
	if _peer.create_server(port, MAX_GUESTS) != OK:
		_peer = null
		notice = "Não deu para abrir a sala"
		changed.emit()
		return false
	_listen()
	state = State.HOST
	notice = ""
	if internet:
		_door = RouterDoor.new()
		_door.answered.connect(_on_router)
		_door.open(port)
		notice = "Falando com o roteador…"
	changed.emit()
	return true


func join(code: String) -> bool:
	var place: Dictionary = RoomCode.decode(code)
	if place.is_empty():
		notice = "Código errado"
		changed.emit()
		return false
	return join_address(place["ip"], place["port"])


func join_address(ip: String, port: int) -> bool:
	leave()
	_peer = ENetMultiplayerPeer.new()
	if _peer.create_client(ip, port) != OK:
		_peer = null
		return false
	_listen()
	state = State.JOINING
	notice = "Entrando…"
	_join_since = Time.get_ticks_msec()
	changed.emit()
	return true


func home_code() -> String:
	return RoomCode.encode(RoomCode.home_address(), _port) if state == State.HOST else ""


func player_count() -> int:
	return _step.slots.size() if _playing else 1


## Sai da partida. O convidado volta para o próprio clube, com a própria run.
func leave(why: String = "") -> void:
	var was_guest: bool = _playing and slot > 0
	_close()
	notice = why
	if was_guest:
		Session.is_visitor = false
		Session.clear()
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred(Session.LOBBY)
	changed.emit()


func _close() -> void:
	if _playing:
		_stop_playing()
	if _door:
		_door.close()
		_door = null
	if _peer:
		_peer.close()
		_peer = null
	internet_code = ""
	_slot_of.clear()
	_waiting.clear()
	slot = 0
	state = State.OFF


func _stop_playing() -> void:
	_playing = false
	Pilot.main().feed(null)
	Party.clear()


func _on_router(address: String) -> void:
	if state != State.HOST:
		return
	internet_code = RoomCode.encode(address, _port)
	notice = "" if internet_code else "O roteador não deixou: só vale na mesma rede"
	changed.emit()


func _listen() -> void:
	_peer.peer_connected.connect(_on_connected)
	_peer.peer_disconnected.connect(_on_gone)


func _on_connected(id: int) -> void:
	if state == State.JOINING:
		_tell(id, Kind.HELLO, VERSION)
		state = State.WAITING
		notice = "Esperando a equipe voltar ao clube"
		changed.emit()


func _on_gone(id: int) -> void:
	_waiting.erase(id)
	if state != State.HOST:
		leave.call_deferred("A sala fechou")
		return
	if _slot_of.has(id):
		if _playing:
			_step.drop(_slot_of[id])
		_slot_of.erase(id)
	changed.emit()


func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION:
		_pointer = true
	elif event is InputEventScreenTouch or event is InputEventJoypadButton:
		_pointer = false


func _process(_delta: float) -> void:
	if state == State.OFF:
		return
	_pump()
	if state == State.JOINING and Time.get_ticks_msec() - _join_since > JOIN_PATIENCE:
		leave("Ninguém atendeu nesse código")


func _physics_process(_delta: float) -> void:
	if state == State.OFF:
		return
	_pump()
	if state == State.HOST and _waiting and _in_lobby() and _next_scene.is_empty():
		_invite()
	if not _start.is_empty():
		_begin()
	if _playing:
		_play_tick()


func _in_lobby() -> bool:
	var scene: Node = get_tree().current_scene
	return scene != null and scene.scene_file_path == Session.LOBBY


## Host: quem espera entra, e todos começam juntos no clube.
func _invite() -> void:
	for id: int in _waiting:
		for free: int in range(1, MAX_GUESTS + 1):
			if free not in _slot_of.values():
				_slot_of[id] = free
				break
	_waiting.clear()
	var player: AgentCube = get_tree().current_scene.get_node("Player")
	Session.store(player)
	_order_start(-1)


## Host: manda todos montarem a mesma cena, com a mesma run e a mesma semente.
func _order_start(floor_index: int) -> void:
	_epoch += 1
	var slots: Array[int] = [0]
	slots.append_array(_slot_of.values())
	var slowest: float = 0.0
	for id: int in _slot_of:
		var link: ENetPacketPeer = _peer.get_peer(id)
		slowest = maxf(slowest, link.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	var order: Dictionary = {
		"epoch": _epoch,
		"seed": randi(),
		"slots": slots,
		"delay": clampi(ceili(slowest / TICK_MS) + 2, 3, 14),
		"floor": floor_index,
		"run": Session.export_run(),
		"wishes": Party.wishes,
	}
	for id: int in _slot_of:
		order["slot"] = _slot_of[id]
		_tell(id, Kind.START, order)
	order["slot"] = 0
	_start = order


func _begin() -> void:
	var order: Dictionary = _start
	_start = {}
	if slot == 0 and state != State.HOST:
		state = State.GUEST
	notice = ""
	slot = order["slot"]
	_epoch = order["epoch"]
	_seed = order["seed"]
	_step = Lockstep.new()
	_step.setup(slot == 0, order["slots"], order["delay"])
	_acked.clear()
	_checks.clear()
	_their_checks.clear()
	tick = 0
	_taps = 0
	Party.clear()
	for place: int in _step.slots:
		if place > 0:
			Party.join_remote(place)
	Party.read_wishes(order.get("wishes"))
	Pilot.main().feed(PilotFrame.new())
	Session.is_visitor = slot > 0
	_playing = true
	SimClock.restart()
	seed(_seed)
	Session.import_run(order["run"])
	var floor_index: int = order["floor"]
	Session.first_floor = maxi(floor_index, 0)
	_open_scene(Session.LOBBY if floor_index < 0 else Session.MISSION)
	changed.emit()


func _open_scene(path: String) -> void:
	_next_scene = ""
	var tree: SceneTree = get_tree()
	tree.paused = false
	if tree.current_scene:
		tree.current_scene.free()
	# Mundo físico novo: o antigo guarda a ordem dos corpos que cada máquina teve antes.
	# O velho fica seguro até a tela trocar.
	var old: World3D = tree.root.find_world_3d()
	tree.root.world_3d = World3D.new()
	var scene: Node = (load(path) as PackedScene).instantiate()
	tree.root.add_child(scene)
	tree.current_scene = scene
	Session.save()
	old = null


func _play_tick() -> void:
	_sample()
	_send_frames()
	if not _wait_for(tick):
		return
	seed(hash([_seed, tick]))
	if not _next_scene.is_empty():
		_open_scene(_next_scene)
	if tick % CHECK_EVERY == 0:
		_check_state()
	for gone: int in _step.leaving(tick):
		_remove_guest(gone)
	Pilot.main().feed(_step.frame_of(tick, 0))
	for pilot: Pilot in Party.guests:
		pilot.feed(_step.frame_of(tick, pilot.slot))
	_step.forget_before(tick)
	tick += 1


## Segura o jogo até o pacote do quadro chegar. Falso se a partida acabou ou recomeçou.
func _wait_for(wanted: int) -> bool:
	var since: int = Time.get_ticks_msec()
	var sent: int = since
	while not _step.has(wanted):
		_pump()
		if not _playing or not _start.is_empty():
			return false
		var now: int = Time.get_ticks_msec()
		if now - since > PATIENCE:
			_give_up()
			since = now
			if not _playing:
				return false
		if now - sent >= RESEND:
			sent = now
			_send_frames()
		OS.delay_usec(300)
	return true


## Quem não responde sai; sem o host, não há partida.
func _give_up() -> void:
	if state != State.HOST:
		leave("O host não responde")
		return
	for id: int in _slot_of.keys():
		if _step.next_input.get(_slot_of[id], 0) <= _step.next_bundle:
			_peer.disconnect_peer(id, true)
			_on_gone(id)


func _remove_guest(gone: int) -> void:
	for pilot: Pilot in Party.guests.duplicate():
		if pilot.slot != gone:
			continue
		var scene: Node = get_tree().current_scene
		var squad: Squad = scene.get_node_or_null("Squad") as Squad
		if squad:
			squad.party.drop(pilot)
		else:
			Party.leave(pilot)
	changed.emit()


## O comando desta máquina, para daqui a alguns quadros.
func _sample() -> void:
	var frame: PilotFrame = PilotFrame.new()
	frame.bits = _taps
	_taps = 0
	if ShopScreen.is_open:
		# As teclas só andam na tela desta máquina; o que viaja é a escolha pronta.
		frame.bits &= ShopScreen.pick_mask()
		_step.add_input(slot, tick + _step.delay, frame.pack())
		return
	frame.bits |= Pilot.read_local()
	if GameMenu.is_open or InventoryScreen.is_open:
		_step.add_input(slot, tick + _step.delay, PilotFrame.new().pack())
		return
	frame.move = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	frame.pointer = _pointer
	if _pointer:
		frame.aim = _ground_under_pointer()
	_step.add_input(slot, tick + _step.delay, frame.pack())


func _ground_under_pointer() -> Vector3:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.ZERO
	var mouse: Vector2 = get_viewport().get_mouse_position()
	var ground: Plane = Plane(Vector3.UP, AgentAim.EYE.y)
	var point: Variant = ground.intersects_ray(
		camera.project_ray_origin(mouse), camera.project_ray_normal(mouse)
	)
	return point if point != null else Vector3.ZERO


## Soma dos corpos: igual em todas as máquinas, ou alguma divergiu.
func _check_state() -> void:
	var sum: int = _fingerprint()
	if state == State.HOST:
		_checks[tick] = sum
		_checks.erase(tick - CHECK_EVERY * 40)
		_compare(tick)
	else:
		_tell(1, Kind.CHECK, [_epoch, tick, sum])


func _fingerprint() -> int:
	var parts: Array = [_next_scene]
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		if life:
			parts.append(life.body().global_position)
			parts.append(life.health)
	return hash(parts)


func _compare(when: int) -> void:
	if not _their_checks.has(when) or not _checks.has(when):
		return
	if _their_checks[when] != _checks[when]:
		push_warning("Online: máquinas diferentes no quadro %d" % when)
		_restart_together()
	_their_checks.erase(when)


## Volta todos ao começo do andar (ou ao clube) com os dados do host.
func _restart_together() -> void:
	var scene: Node = get_tree().current_scene
	var director: BunkerDirector = scene.get_node_or_null("Director") as BunkerDirector
	if director:
		Session.store_squad(director.squad)
		Session.store(director.squad.player)
		_order_start(director.floor_index)
	else:
		Session.store(scene.get_node("Player") as AgentCube)
		_order_start(-1)


func _pump() -> void:
	if _peer == null:
		return
	_peer.poll()
	while _peer and _peer.get_available_packet_count() > 0:
		var from: int = _peer.get_packet_peer()
		var data: PackedByteArray = _peer.get_packet()
		if data.size() > 1:
			_hear(from, data)


func _is_connected() -> bool:
	return _peer and _peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _tell(id: int, kind: Kind, what: Variant) -> void:
	if not _is_connected():
		return
	var data: PackedByteArray = PackedByteArray([kind])
	data.append_array(var_to_bytes(what))
	_peer.set_target_peer(id)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	_peer.put_packet(data)


func _hear(from: int, data: PackedByteArray) -> void:
	var kind: int = data[0]
	if kind == Kind.INPUT or kind == Kind.BUNDLE:
		_hear_frames(from, data)
		return
	# `bytes_to_var` nunca monta objetos: só dados.
	var what: Variant = bytes_to_var(data.slice(1))
	if state == State.HOST:
		if kind == Kind.HELLO:
			_welcome(from, what)
		elif kind == Kind.CHECK and _is_check(what) and _slot_of.has(from):
			_their_checks[what[1]] = what[2]
			_compare(what[1])
	elif from == 1 and kind == Kind.START and what is Dictionary and _is_order(what):
		_start = what
	elif from == 1 and kind == Kind.FULL:
		leave.call_deferred("O jogo do host é de outra versão")


func _welcome(id: int, what: Variant) -> void:
	if _slot_of.has(id) or id in _waiting:
		return
	if not what is String or what != VERSION:
		_tell(id, Kind.FULL, 0)
		return
	_waiting.append(id)
	changed.emit()


func _is_check(what: Variant) -> bool:
	if not what is Array or (what as Array).size() != 3 or what[0] != _epoch:
		return false
	return what[1] is int and what[2] is int


func _is_order(what: Dictionary) -> bool:
	for key: String in ["epoch", "seed", "slot", "delay", "floor"]:
		if not what.get(key) is int:
			return false
	if not what.get("slots") is Array or not what.get("run") is Dictionary:
		return false
	var slots: Array[int] = []
	for place: Variant in what["slots"]:
		if not place is int or place < 0 or place >= Lockstep.SLOTS:
			return false
		slots.append(place)
	what["slots"] = slots
	return what["slot"] in slots and what["delay"] in range(1, 60) and what["floor"] in range(-1, 3)


## Comandos ou pacotes: sempre desde o último que o outro lado confirmou.
func _send_frames() -> void:
	if slot > 0:
		var from: int = _acked.get(1, _step.delay)
		_send_batch(1, Kind.INPUT, from, _step.inputs_from(slot, from), _step.next_bundle)
		return
	for id: int in _slot_of:
		if not _step.next_input.has(_slot_of[id]):
			continue
		var from: int = _acked.get(id, _step.delay)
		var got: int = _step.next_input[_slot_of[id]]
		_send_batch(id, Kind.BUNDLE, from, _step.bundles_from(from), got)


func _send_batch(id: int, kind: Kind, from: int, list: Array[PackedByteArray], got: int) -> void:
	var data: PackedByteArray = PackedByteArray()
	data.resize(10)
	data[0] = kind
	data[1] = _epoch & 255
	data.encode_u32(2, got)
	data.encode_u32(6, from)
	for piece: PackedByteArray in list:
		data.append_array(piece)
	if not _is_connected():
		return
	_peer.set_target_peer(id)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_peer.put_packet(data)


func _hear_frames(from: int, data: PackedByteArray) -> void:
	if not _playing or data.size() < 10 or data[1] != _epoch & 255:
		return
	if state == State.HOST and not _slot_of.has(from):
		return
	_acked[from] = maxi(_acked.get(from, 0), data.decode_u32(2))
	var first: int = data.decode_u32(6)
	var size: int = PilotFrame.SIZE if state == State.HOST else Lockstep.BUNDLE
	for i: int in (data.size() - 10) / size:
		var piece: PackedByteArray = data.slice(10 + i * size, 10 + (i + 1) * size)
		if state == State.HOST:
			_step.add_input(_slot_of[from], first + i, piece)
		else:
			_step.add_bundle(first + i, piece)
