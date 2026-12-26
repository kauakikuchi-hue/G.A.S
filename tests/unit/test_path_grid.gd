extends GutTest
## Caminhos do bunker: nenhuma sala, caixa ou ponto especial fica fora de alcance.


func after_each() -> void:
	PathGrid.current = null


func test_way_goes_around_a_wall() -> void:
	var grid: PathGrid = PathGrid.new(Vector2i(9, 9))
	for y: int in 7:
		grid.set_solid(Vector2i(4, y), true)
	grid.weigh_edges()
	var points: PackedVector3Array = grid.way(Vector3(1.5, 0, 1.5), Vector3(7.5, 0, 1.5))
	assert_gt(points.size(), 10, "passa por baixo da parede")
	for point: Vector3 in points:
		assert_false(grid.is_blocked(PathGrid.tile_of(point)))


func test_free_spot_stops_before_the_wall() -> void:
	var grid: PathGrid = PathGrid.new(Vector2i(9, 9))
	grid.set_solid(Vector2i(5, 1), true)
	var spot: Vector3 = grid.free_spot(Vector3(1.5, 0, 1.5), Vector3(7.5, 0, 1.5))
	assert_lt(spot.x, 5.0)


func test_every_corner_of_the_bunker_is_reachable() -> void:
	var data: FloorData = load("res://data/floor_1.tres")
	for number: int in 12:
		var rng: RandomNumberGenerator = RandomNumberGenerator.new()
		rng.seed = number
		var features: Array[StringName] = [&"marks", &"radio", &"bodies", &"station0", &"wounded"]
		var plan: FloorPlan = FloorPlan.make(rng, data.room_count, features, false)
		var map: FloorMap = FloorMap.new()
		add_child(map)
		map.build(plan, data)
		for link: FloorLink in plan.links:
			map._mark_door(link, false)
		var from: Vector3 = FloorMap.center_of(plan.start)
		for cell: Vector2i in plan.rooms:
			for letter: String in ["e", "L", "s"]:
				for spot: Vector3 in map.spots(cell, letter):
					var points: PackedVector3Array = map.grid.way(from, spot)
					var gap: float = 99.0
					if not points.is_empty():
						gap = points[-1].distance_to(spot)
					elif cell == plan.start:
						gap = 0.0
					if gap > 1.5:
						fail_test(
							"semente %d sala %s letra %s fora de alcance" % [number, cell, letter]
						)
		map.free()
	pass_test("tudo ao alcance")


func test_caminho_da_a_volta_no_perigo() -> void:
	var grid: PathGrid = PathGrid.new(Vector2i(15, 15))
	var from: Vector3 = Vector3(1.5, 0.0, 7.5)
	var to: Vector3 = Vector3(13.5, 0.0, 7.5)
	var middle: Vector3 = Vector3(7.5, 0.0, 7.5)
	for point: Vector3 in grid.way(from, to, middle, 3.0):
		assert_gt(point.distance_to(middle), 2.9)
	assert_eq(grid.way(from, to).size(), 12, "sem perigo, volta a ser reto")


## A quina está dentro do perigo e só abre para o lado dele: a saída passa por ali mesmo.
func test_da_quina_sai_pelo_chao_livre() -> void:
	var grid: PathGrid = PathGrid.new(Vector2i(12, 12))
	for tile: Vector2i in [Vector2i(8, 6), Vector2i(8, 7), Vector2i(7, 7), Vector2i(6, 7)]:
		grid.set_solid(tile, true)
	var danger: Vector3 = Vector3(5.5, 0.0, 5.5)
	assert_eq(grid.way_out(Vector3(7.7, 0.0, 6.6), danger, 3.0), Vector3(7.5, 0.0, 5.5))
	assert_eq(grid.way_out(Vector3(7.5, 0.0, 5.5), danger, 3.0), Vector3(8.5, 0.0, 5.5))


func test_sem_saida_do_perigo_nao_inventa_caminho() -> void:
	var grid: PathGrid = PathGrid.new(Vector2i(5, 5))
	var middle: Vector3 = Vector3(2.5, 0.0, 2.5)
	assert_false(grid.way_out(middle, middle, 9.0).is_finite())


func test_corpo_largo_da_a_volta_na_fresta() -> void:
	var grid: PathGrid = PathGrid.new(Vector2i(14, 14))
	for y: int in 14:
		for x: int in 14:
			var border: bool = x in [0, 13] or y in [0, 13]
			# Muro no meio, com uma fresta de um quadrado e uma passagem de três.
			var wall: bool = y == 6 and x != 3 and x not in [9, 10, 11]
			if border or wall:
				grid.set_solid(Vector2i(x, y), true)
	var from: Vector3 = Vector3(3.5, 0, 2.5)
	var to: Vector3 = Vector3(3.5, 0, 10.5)
	var narrow: Array[Vector3] = Array(Array(grid.way(from, to)), TYPE_VECTOR3, &"", null)
	assert_true(narrow.has(Vector3(3.5, 0, 6.5)), "o agente passa pela fresta")
	var wide: Array[Vector3] = Array(Array(grid.wide_way(from, to)), TYPE_VECTOR3, &"", null)
	assert_true(wide.has(Vector3(10.5, 0, 6.5)), "o Bruto usa a passagem larga")
	grid.set_solid(Vector2i(10, 6), true)
	assert_eq(grid.wide_way(from, to).size(), 0, "fechada, não cabe em lugar nenhum")


func test_corpo_largo_sai_do_recanto_e_volta_ao_tamanho() -> void:
	var grid: PathGrid = PathGrid.new(Vector2i(14, 14))
	for y: int in 14:
		for x: int in 14:
			# Recanto à esquerda, com saída de um quadrado só.
			if x in [0, 13] or y in [0, 13] or (x == 4 and y != 6):
				grid.set_solid(Vector2i(x, y), true)
				_wall(Vector3(x + 0.5, 1.0, y + 0.5))
	PathGrid.current = grid
	_wall(Vector3(7, -0.5, 7), Vector3(14, 1, 14))
	var brute: EnemyCube = (
		(load("res://enemies/enemy_brute.tscn") as PackedScene).instantiate() as EnemyCube
	)
	brute.position = Vector3(2.5, 0, 6.5)
	add_child_autofree(brute)
	brute.set_physics_process(false)
	await wait_physics_frames(2)
	var shape: CollisionShape3D = brute.get_node("CollisionShape3D")
	var squeeze: BodySqueeze = BodySqueeze.new()
	var steer: WallSteer = WallSteer.new()
	var goal: Vector3 = Vector3(9.5, 0, 6.5)
	var squeezed: bool = false
	for i: int in 420:
		await wait_physics_frames(1)
		var to: Vector3 = goal - brute.global_position
		to.y = 0.0
		if to.length() < 1.0:
			break
		var before: Vector3 = brute.global_position
		var wanted: Vector3 = steer.steer(brute, to.normalized(), to.length(), 0.9) * 3.0
		brute.velocity = wanted
		brute.move_and_slide()
		squeeze.update(brute, shape, wanted, before, false)
		squeezed = squeezed or squeeze.is_tight()
	assert_gt(brute.global_position.x, 7.0, "saiu do recanto")
	assert_true(squeezed)
	assert_eq(shape.scale, Vector3.ONE)


func _wall(at: Vector3, size: Vector3 = Vector3(1, 2, 1)) -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	body.position = at
	add_child_autofree(body)
