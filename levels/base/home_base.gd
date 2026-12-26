class_name HomeBase
extends Node3D
## A base da G.A.S: as salas em volta do bar. Liga cada objeto à tela dele e cuida do que só existe
## na tela de quem joga aqui: salas acesas, portas que correm, paredes furadas na frente do agente.
## Não tem jogador nem câmera; quem a põe no mapa chama `setup` e escuta o elevador (`EXIT`).

const LOCKERS: StringName = &"base_lockers"
const TRAINING: StringName = &"base_training"
const EXIT: StringName = &"base_exit"
## Camadas de luz. Cenário e figurantes têm a deles: a luz que recorta quem joga (`AgentLight`) não
## os alcança, e uma sala pode ser escura sem que o agente de preto suma no chão. Gente recebe de
## cada lâmpada uma gêmea quase branca: o preto não vira marrom debaixo do abajur. A rocha em volta
## só recebe as lâmpadas de serviço.
const SCENERY: int = 2
const ROCK: int = 4
const PEOPLE: int = 8
## O passo fora das salas, nos vãos das portas.
const PASSAGE: StringName = &"step"
## Daqui para dentro da porta, em metros, já se está na sala.
const DOORSTEP: float = 1.0
## Quanto um figurante, com o que tem na mão, passa do meio do corpo dele, em metros.
const BODY: float = 1.8

var rooms: Array[BaseRoom] = []
## Os acontecimentos da folga.
var routine: BaseRoutine

var _map: Node
var _doors: Array[BaseDoor] = []
var _stands: Array[TrophyStand] = []
var _patrons: Array[Patron] = []
## O piso que cada agente está ouvindo, pelo número do objeto dele.
var _grounds: Dictionary[int, StringName] = {}

@onready var _hall: BaseRoom = $Hall


## `map` é a cena aberta: as telas entram nela e é ela que guarda a run.
func setup(map: Node, player: AgentCube) -> HomeBase:
	_map = map
	var watch: TrophyWatch = TrophyWatch.ensure(get_tree())
	watch.see_grade(player.tag)
	for node: Node in map.find_children("*", "Patron", true, false):
		_put_in_layer(node, PEOPLE)
		_patrons.append(node as Patron)
	for stand: TrophyStand in _stands:
		stand.refresh()
	for node: Node in find_children("*", "Memorial", true, false):
		(node as Memorial).refresh()
	routine = BaseRoutine.new().setup(self, map, player, _patrons)
	add_child(routine)
	add_child(CasualtyDesk.new().setup(map, player))
	return self


func _ready() -> void:
	_put_in_layer(self, SCENERY)
	for around: Node in [$Rock, $Service]:
		_put_in_layer(around, ROCK)
	for node: Node in find_children("*", "BaseRoom", true, false):
		rooms.append(node as BaseRoom)
	for node: Node in find_children("*", "BaseDoor", true, false):
		_doors.append(node as BaseDoor)
	for node: Node in find_children("*", "TrophyStand", true, false):
		_stands.append(node as TrophyStand)
	for spot: InteractSpot in spots(LOCKERS):
		spot.used.connect(func(who: AgentCube) -> void: HubScreens.locker(_map, who))
	for spot: InteractSpot in spots(TRAINING):
		spot.used.connect(func(who: AgentCube) -> void: HubScreens.training(_map, who))


func _process(delta: float) -> void:
	var at: PackedVector3Array = people()
	WallCut.update(at)
	var others: PackedVector3Array = routine.openers() if routine else PackedVector3Array()
	for door: BaseDoor in _doors:
		door.watch(at, delta, others)
	for agent: AgentCube in _agents():
		_step_on(agent, ground_at(agent.global_position))
	var reading: bool = _is_anyone_here_in(_hall)
	for stand: TrophyStand in _stands:
		stand.show_plate(reading)
	look_from(get_viewport().get_camera_3d())


## Os objetos de usar de um tipo: `LOCKERS`, `TRAINING` ou `EXIT`. O mapa escreve neles o que muda,
## como o nome da missão e os pontos por gastar.
func spots(kind: StringName) -> Array[InteractSpot]:
	var found: Array[InteractSpot] = []
	for node: Node in find_children("*", "InteractSpot", true, false):
		if node.is_in_group(kind):
			found.append(node as InteractSpot)
	return found


## Os pés de todos os agentes de jogador.
func people() -> PackedVector3Array:
	var at: PackedVector3Array = []
	for agent: AgentCube in _agents():
		at.append(agent.global_position)
	return at


func room_named(id: StringName) -> BaseRoom:
	return get_node(NodePath(id)) as BaseRoom


func ground_at(point: Vector3) -> StringName:
	for room: BaseRoom in rooms:
		if room.holds(point):
			return room.ground
	return PASSAGE


## Acende só as salas e anima só os figurantes que cabem na tela desta câmera. De perto e de
## frente, no balcão, as salas ficam como estão e todo figurante anda.
func look_from(camera: Camera3D) -> void:
	if camera == null or camera.projection != Camera3D.PROJECTION_ORTHOGONAL:
		for body: Patron in _patrons:
			body.on_screen = true
		return
	var tall: float = camera.size
	var shape: Vector2 = get_viewport().get_visible_rect().size
	var wide: float = tall * shape.x / maxf(shape.y, 1.0)
	var view: Rect2 = Rect2(Vector2(-wide, -tall) * 0.5, Vector2(wide, tall))
	var inside: Transform3D = camera.global_transform.affine_inverse()
	for room: BaseRoom in rooms:
		var box: AABB = room.bounds()
		var spread: Rect2 = Rect2()
		for i: int in 8:
			var corner: Vector3 = inside * box.get_endpoint(i)
			var at: Vector2 = Vector2(corner.x, corner.y)
			spread = Rect2(at, Vector2.ZERO) if i == 0 else spread.expand(at)
		room.set_seen(view.intersects(spread))
	var around: Rect2 = view.grow(BODY)
	for body: Patron in _patrons:
		var middle: Vector3 = inside * (body.body_point() + Vector3.UP)
		body.on_screen = around.has_point(Vector2(middle.x, middle.y))


func _agents() -> Array[AgentCube]:
	var found: Array[AgentCube] = []
	for node: Node in get_tree().get_nodes_in_group(ShopFront.CROWD):
		if node is AgentCube:
			found.append(node as AgentCube)
	return found


## Se alguém que joga nesta tela está na sala ou no vão da porta dela. No online, quem está em
## outra máquina não conta.
func _is_anyone_here_in(room: BaseRoom) -> bool:
	for agent: AgentCube in _agents():
		var here: bool = not Online.on() or agent.pilot.slot == Online.my_slot()
		if here and room.holds(agent.global_position, DOORSTEP):
			return true
	return false


func _step_on(agent: AgentCube, ground: StringName) -> void:
	if _grounds.get(agent.get_instance_id(), &"") == ground:
		return
	_grounds[agent.get_instance_id()] = ground
	agent.steps.set_ground(ground)


func _put_in_layer(root: Node, layer: int) -> void:
	for node: Node in root.find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).layers = layer
