extends GutTest
## O veneno no chão: ninguém é obrigado a pisar nele para passar, nem a IA fica presa atrás dele.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")

var _director: BunkerDirector


func after_each() -> void:
	PathGrid.current = null


## O andar desta semente, com a mancha já solta em todas as salas em que ela cabe.
func _leak_on(dice: int, letter: String = "D", floor_index: int = 1) -> MishapGasLeak:
	seed(dice)
	var room: Node = BUNKER.instantiate()
	var player: AgentCube = room.get_node("Player")
	player.is_player = false
	player.tag = "1" + letter
	_director = room.get_node("Director")
	_director.rng.seed = dice
	add_child_autofree(room)
	_director.start_floor(floor_index)
	var leak: MishapGasLeak = MishapGasLeak.new()
	leak.setup(_director, _director.plan.rooms[_director.plan.exit])
	_director.add_child(leak)
	leak.begin()
	await wait_physics_frames(_director.plan.rooms.size() + 1)
	return leak


## Nas sementes 18 e 24 a mancha tampava o corredor da sala em cruz e a equipe ficava indo e vindo;
## na 21, o 5 ficou preso num canto atrás dela.
func test_a_mancha_deixa_passagem_em_toda_sala() -> void:
	for dice: int in [18, 24, 21, 1]:
		var leak: MishapGasLeak = await _leak_on(dice)
		assert_gt(leak._spots.size(), 5, "o andar tem veneno")
		for spot: Vector3 in leak._spots:
			var cell: Vector2i = FloorMap.cell_of(spot)
			var area: Rect2i = Rect2i(cell * FloorMap.CELL, Vector2i.ONE * FloorMap.CELL)
			var grid: PathGrid = PathGrid.current
			assert_false(grid.is_blocked(PathGrid.tile_of(spot)), "no chão, à vista")
			for reach: float in MishapGasLeak.SHUT:
				var shut: Array[Vector2i] = PathGrid.tiles_around(spot, reach)
				var what: String = "semente %d sala %s raio %.1f" % [dice, cell, reach]
				assert_lte(grid.parts(area, shut), grid.parts(area), what)
			for door: FloorDoor in _director.map.doors:
				assert_gte(door.global_position.distance_to(spot), MishapGasLeak.DOOR_GAP)


## Na semente 6 do metrô a mancha entrava numa quina entre dois móveis. Quem estava ali fugia em
## linha reta, empurrava o móvel e nunca mais saía. Na 24, a volta pela beirada dava noutro móvel.
func test_quem_esta_numa_quina_da_mancha_acha_a_saida() -> void:
	for floor_of: Array in [[6, "B", 0], [24, "D", 1]]:
		var leak: MishapGasLeak = await _leak_on(floor_of[0], floor_of[1], floor_of[2])
		_only_the_way(leak)
		var tried: int = 0
		for spot: Vector3 in leak._spots:
			for corner: Vector3 in _corners(spot).slice(-1):
				tried += 1
				var frames: int = await _frames_to_leave(corner, spot)
				assert_lt(frames, 100, "semente %d, de %s" % [floor_of[0], corner])
		assert_gt(tried, 5, "há quina para provar")
		_director.get_parent().free()


## Só o caminho importa: sem mutante, sem imprevisto e sem ninguém cair. As paredes ficam.
func _only_the_way(leak: MishapGasLeak) -> void:
	leak.process_mode = Node.PROCESS_MODE_DISABLED
	_director.set_physics_process(false)
	for node: Node in _director.find_children("*", "EnemyCube", true, false):
		node.free()
	for agent: AgentCube in _director.squad.members:
		agent.damageable.shielded = true


## Quantos quadros um aliado posto em `from` leva para ficar fora da mancha.
func _frames_to_leave(from: Vector3, spot: Vector3) -> int:
	var squad: Squad = _director.squad
	var ally: AgentCube = squad.members[1]
	ally.global_position = from
	squad.player.global_position = _across(from, spot)
	squad.hazard = spot
	squad.hazard_radius = MishapGasLeak.RADIUS
	for i: int in 100:
		await wait_physics_frames(1)
		if ally.global_position.distance_to(spot) > MishapGasLeak.RADIUS + AgentBrain.HAZARD_EDGE:
			return i
	return 100


## O chão da sala mais para o outro lado da mancha: é para lá que o aliado quer ir.
func _across(from: Vector3, spot: Vector3) -> Vector3:
	var corner: Vector2i = FloorMap.cell_of(spot) * FloorMap.CELL
	var best: Vector3 = spot
	for x: int in FloorMap.CELL:
		for y: int in FloorMap.CELL:
			var at: Vector3 = PathGrid.center_of(corner + Vector2i(x, y))
			var farther: bool = (at - best).dot(spot - from) > 0.0
			if farther and not PathGrid.current.is_blocked(PathGrid.tile_of(at)):
				best = at
	return best


## O chão da mancha de onde não se sai em linha reta para fora.
func _corners(spot: Vector3) -> Array[Vector3]:
	var found: Array[Vector3] = []
	for tile: Vector2i in PathGrid.tiles_around(spot, MishapGasLeak.RADIUS):
		var at: Vector3 = PathGrid.center_of(tile)
		var tight: bool = not PathGrid.current.is_blocked(tile)
		for turn: float in [-0.5, 0.0, 0.5]:
			var ahead: Vector3 = at + (at - spot).normalized().rotated(Vector3.UP, turn)
			tight = tight and PathGrid.current.is_blocked(PathGrid.tile_of(ahead))
		if tight:
			found.append(at)
	return found
