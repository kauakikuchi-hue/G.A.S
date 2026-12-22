extends GutTest
## O sorteio do andar: sempre dá para terminar, com qualquer semente.

const SEEDS: int = 300
const FEATURES: Array[StringName] = [&"marks", &"radio", &"bodies", &"station", &"wounded"]


func _plan(number: int, locked: bool) -> FloorPlan:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = number
	return FloorPlan.make(rng, 11, FEATURES, locked)


func test_todo_andar_da_para_terminar() -> void:
	var bad: int = 0
	for i: int in SEEDS:
		if not _plan(i, i % 2 == 0).can_finish():
			bad += 1
	assert_eq(bad, 0)


func test_andar_tem_o_tamanho_e_todas_as_pecas() -> void:
	var bad: int = 0
	for i: int in SEEDS:
		var plan: FloorPlan = _plan(i, true)
		if plan.rooms.size() != 11 or plan.rooms[plan.exit].depth < 4:
			bad += 1
		for feature: StringName in FEATURES + [&"key"]:
			if plan.room_with(feature) == null:
				bad += 1
	assert_eq(bad, 0)


func test_saida_so_tem_uma_porta() -> void:
	for i: int in SEEDS:
		var plan: FloorPlan = _plan(i, false)
		assert_eq(plan.neighbors(plan.exit).size(), 1)


func test_ordem_muda_de_uma_run_para_outra() -> void:
	var seen: Dictionary = {}
	for i: int in 20:
		seen[str(_plan(i, false).rooms.keys())] = true
	assert_gt(seen.size(), 10)


func test_salas_tem_portas_livres_e_tamanho_certo() -> void:
	var all: Array[PackedStringArray] = []
	all.append_array(RoomLayouts.START)
	all.append_array(RoomLayouts.EXIT)
	all.append_array(RoomLayouts.ROOMS)
	all.append_array(RoomLayouts.HALLS)
	# Por índice e medindo a cópia: aqui o Godot 4.8 erra o tamanho da lista original.
	for i: int in all.size():
		var layout: PackedStringArray = all[i]
		for turns: int in 4:
			var room: PackedStringArray = RoomLayouts.turned(layout, turns, turns == 1)
			assert_eq(room.size(), RoomLayouts.SIZE)
			for row: String in room:
				assert_eq(row.length(), RoomLayouts.SIZE)
			for x: int in range(6, 9):
				assert_false(RoomLayouts.is_solid(room[0][x]))
				assert_false(RoomLayouts.is_solid(room[1][x]))
