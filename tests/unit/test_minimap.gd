extends GutTest
## O mapa do andar: barato quando nada muda, certo quando uma sala abre.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _director: BunkerDirector
var _player: AgentCube
var _hud: CombatHud
var _map: Minimap


func before_each() -> void:
	Session.clear()
	Party.clear()
	var room: Node = BUNKER.instantiate()
	add_child_autofree(room)
	_director = room.get_node("Director")
	_player = room.get_node("Player")
	_hud = room.get_node("CombatHud")
	_map = _hud.get_node("Minimap")
	await wait_process_frames(4)


func after_each() -> void:
	Session.clear()
	Party.clear()
	PathGrid.current = null


func _watch_drawing() -> Array[int]:
	var count: Array[int] = [0]
	_map.draw.connect(func() -> void: count[0] += 1)
	return count


func test_andar_nao_redesenha_o_mapa_mas_a_bolinha_anda() -> void:
	var drawn: Array[int] = _watch_drawing()
	var before: Vector2 = _map.dot_spot()
	_player.global_position += Vector3(4.0, 0.0, 0.0)
	await wait_process_frames(3)
	assert_eq(drawn[0], 0)
	assert_almost_eq(_map.dot_spot().x - before.x, 4.0 / FloorMap.CELL * 23.0, 0.6)


func test_bolinha_fica_dentro_do_quadrado_da_sala() -> void:
	var rooms: Dictionary[Vector2i, FloorRoom] = _director.map.plan.rooms
	for cell: Vector2i in rooms:
		_player.global_position = FloorMap.center_of(cell)
		await wait_process_frames(1)
		var box: Rect2 = Minimap.box_of(cell, rooms.keys())
		assert_true(box.grow(-4.0).has_point(_map.dot_spot()), str(cell))


func test_sala_nova_e_porta_destrancada_redesenham() -> void:
	var drawn: Array[int] = _watch_drawing()
	_director.map.open_room(_director.map.plan.neighbors(_director.map.plan.start)[0])
	await wait_process_frames(2)
	assert_eq(drawn[0], 1)
	var link: FloorLink = _director.map.plan.links[0]
	link.kind = (
		FloorLink.Kind.OPEN if link.kind == FloorLink.Kind.LOCKED else FloorLink.Kind.LOCKED
	)
	await wait_process_frames(2)
	assert_eq(drawn[0], 2)


func test_andar_novo_redesenha() -> void:
	var drawn: Array[int] = _watch_drawing()
	_director.start_floor(1)
	await wait_process_frames(3)
	assert_gt(drawn[0], 0)


func test_borda_de_dano_so_existe_quando_aparece() -> void:
	var edge: ColorRect = _hud.get_node("Hurt")
	assert_false(edge.visible, "invisível, ela ainda pintaria a tela inteira")
	var hit: AttackData = load("res://data/attack_sniper.tres")
	_player.damageable.take_hit(hit, Vector3.FORWARD, _player.global_position, 5.0)
	await wait_process_frames(1)
	assert_true(edge.visible)
