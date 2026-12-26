extends GutTest
## Regras da base: o que liga e desliga, portas, recorte das paredes e se dá para andar por tudo.

const BASE: PackedScene = preload("res://levels/base/base.tscn")
const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
## O corpo do agente tem 0,8 m de lado. Com 1,1 m passando por tudo, ninguém anda raspando.
const BODY: Vector3 = Vector3(1.1, 0.86, 1.1)
## O passo da malha que percorre a base.
const STEP: float = 0.3
## Quão perto de um lugar sem objeto já é ter chegado.
const NEAR: float = 0.6
## Lugares do bar aonde o jogador precisa chegar além dos objetos de usar.
const PLACES: Dictionary[String, Vector3] = {
	"frente do palco": Vector3(3.8, 0.0, -3.3),
	"sinuca": Vector3(6.1, 0.0, 5.8),
	"cabine do canto": Vector3(-6.4, 0.0, 5.9),
}

var _start: Vector3 = Vector3.ZERO


func _base() -> HomeBase:
	var base: HomeBase = BASE.instantiate() as HomeBase
	add_child_autofree(base)
	return base


func _camera(at: Vector3) -> Camera3D:
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 14.0
	add_child_autofree(camera)
	camera.look_at_from_position(at + IsoCamera.compute_offset(35.0, 45.0, 30.0), at, Vector3.UP)
	return camera


func test_sala_sabe_quem_esta_dentro() -> void:
	for room: BaseRoom in _base().rooms:
		var area: Rect2 = room.area()
		var middle: Vector2 = area.get_center()
		assert_true(room.holds(Vector3(middle.x, 0.0, middle.y)), room.name)
		assert_false(room.holds(Vector3(area.end.x + 1.0, 0.0, middle.y)), room.name)


func test_so_a_sala_na_tela_fica_acesa() -> void:
	var base: HomeBase = _base()
	var first: BaseRoom = base.rooms[0]
	var middle: Vector2 = first.area().get_center()
	base.look_from(_camera(Vector3(middle.x, 0.0, middle.y)))
	assert_true(first.is_seen(), "a sala no meio da tela aparece")
	base.look_from(_camera(Vector3(500.0, 0.0, 500.0)))
	for room: BaseRoom in base.rooms:
		assert_false(room.is_seen(), "%s longe da tela apaga" % room.name)


func test_sala_apagada_continua_solida_e_usavel() -> void:
	var base: HomeBase = _base()
	base.look_from(_camera(Vector3(500.0, 0.0, 500.0)))
	for node: Node in get_tree().get_nodes_in_group(InteractSpot.GROUP):
		var spot: InteractSpot = node as InteractSpot
		assert_true(
			spot.is_visible_in_tree(), "%s nao pode depender da tela de cada um" % spot.name
		)
	for room: BaseRoom in base.rooms:
		assert_true((room.get_node("Solid") as Node3D).is_visible_in_tree(), room.name)
		assert_false((room.get_node("Look") as Node3D).visible, room.name)


func test_porta_abre_com_gente_perto_e_nao_tem_colisao() -> void:
	var door: BaseDoor = _base().find_children("*", "BaseDoor", true, false)[0] as BaseDoor
	assert_eq(
		door.find_children("*", "CollisionObject3D", true, false).size(), 0, "porta e so enfeite"
	)
	var here: PackedVector3Array = [door.global_position]
	for i: int in 60:
		door.watch(here, 1.0 / 60.0)
	assert_almost_eq(door.openness(), 1.0, 0.02)
	for i: int in 120:
		door.watch(PackedVector3Array(), 1.0 / 60.0)
	assert_almost_eq(door.openness(), 0.0, 0.02)


func test_recorte_leva_sempre_cinco_lugares() -> void:
	WallCut.update([Vector3(1.0, 0.0, 2.0)])
	var mat: ShaderMaterial = WallCut.MATERIALS[0]
	var sent: PackedVector3Array = mat.get_shader_parameter("agent_pos")
	assert_eq(sent.size(), WallCut.PLACES)
	assert_eq(sent[0], Vector3(1.0, 0.0, 2.0))
	assert_eq(int(mat.get_shader_parameter("agent_count")), 1)
	WallCut.update(PackedVector3Array())
	assert_eq(int(mat.get_shader_parameter("agent_count")), 0)


func test_recorte_so_escreve_quando_alguem_anda() -> void:
	var mat: ShaderMaterial = WallCut.MATERIALS[0]
	var here: PackedVector3Array = [Vector3(3.0, 0.0, 4.0)]
	WallCut.update(here)
	mat.set_shader_parameter("agent_count", 9)
	WallCut.update([Vector3(3.0, 0.0, 4.001)])
	assert_eq(int(mat.get_shader_parameter("agent_count")), 9, "parado, nada vai para a placa")
	WallCut.update([Vector3(3.1, 0.0, 4.0)])
	assert_eq(int(mat.get_shader_parameter("agent_count")), 1, "andou, escreve de novo")


func test_so_anima_o_figurante_que_esta_na_tela() -> void:
	var lobby: Lobby = LOBBY.instantiate() as Lobby
	add_child_autofree(lobby)
	var base: HomeBase = lobby.get_node("Base") as HomeBase
	base.set_process(false)
	var barman: Patron = lobby.get_node("Patrons/Barman") as Patron
	var bather: Patron = (
		(base.find_children("*", "WashroomGag", true, false)[0] as WashroomGag).bather
	)
	base.look_from(_camera(barman.global_position))
	assert_true(barman.on_screen)
	assert_false(bather.on_screen, "longe da tela, não gasta")
	base.look_from(_camera(bather.global_position))
	assert_false(barman.on_screen)
	assert_true(bather.on_screen)
	var close: Camera3D = _camera(barman.global_position)
	close.projection = Camera3D.PROJECTION_PERSPECTIVE
	base.look_from(close)
	assert_true(barman.on_screen, "de perto, no balcão, todo mundo anda")


func test_todo_objeto_tem_nome_e_peca() -> void:
	_base()
	for node: Node in get_tree().get_nodes_in_group(InteractSpot.GROUP):
		var spot: InteractSpot = node as InteractSpot
		assert_ne(spot.title, "", spot.name)
		assert_gt(spot.objects.size(), 0, "%s precisa de uma peca para acender" % spot.name)
		for object: Node3D in spot.objects:
			assert_not_null(object, spot.name)


## Anda pela base inteira com o corpo do agente, de onde ele nasce, como água enchendo o chão.
func test_da_para_chegar_a_tudo_andando() -> void:
	var lobby: Lobby = LOBBY.instantiate() as Lobby
	add_child_autofree(lobby)
	var base: HomeBase = lobby.get_node("Base") as HomeBase
	var player: AgentCube = lobby.get_node("Player") as AgentCube
	_start = player.global_position
	await wait_physics_frames(3)
	var space: PhysicsDirectSpaceState3D = base.get_world_3d().direct_space_state
	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = BODY
	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	var seen: Dictionary[Vector2i, bool] = {Vector2i.ZERO: true}
	var queue: Array[Vector2i] = [Vector2i.ZERO]
	while not queue.is_empty() and seen.size() < 40000:
		var cell: Vector2i = queue.pop_back()
		for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var next: Vector2i = cell + way
			if seen.has(next):
				continue
			var at: Vector3 = _start + Vector3(next.x * STEP, 0.0, next.y * STEP)
			query.transform = Transform3D(Basis(), at + Vector3.UP * 0.48)
			if space.intersect_shape(query, 1).is_empty():
				seen[next] = true
				queue.append(next)
	assert_lt(seen.size(), 40000, "ninguem sai da base")
	for node: Node in get_tree().get_nodes_in_group(InteractSpot.GROUP):
		var spot: InteractSpot = node as InteractSpot
		var reach: float = spot.reach if spot.reach > 0.0 else Interactor.SETTINGS.reach
		assert_true(_reached(seen, spot.global_position, reach), "longe demais: %s" % node.name)
	for place: String in PLACES:
		assert_true(_reached(seen, PLACES[place], NEAR), "nao da para chegar em %s" % place)
	for room: BaseRoom in base.rooms:
		assert_true(_enters(seen, room), "nao da para entrar em %s" % room.name)


func _reached(seen: Dictionary[Vector2i, bool], point: Vector3, within: float) -> bool:
	var to: Vector2 = Vector2(point.x - _start.x, point.z - _start.z)
	for cell: Vector2i in seen:
		if (Vector2(cell) * STEP).distance_to(to) <= within:
			return true
	return false


func _enters(seen: Dictionary[Vector2i, bool], room: BaseRoom) -> bool:
	for cell: Vector2i in seen:
		if room.holds(_start + Vector3(cell.x * STEP, 0.0, cell.y * STEP)):
			return true
	return false
