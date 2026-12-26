extends GutTest
## O prêmio que a porta promete e a sala limpa entrega.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")
const SEEDS: int = 200

var _director: BunkerDirector
var _squad: Squad


func before_each() -> void:
	Session.clear()


func after_each() -> void:
	Session.clear()
	PathGrid.current = null


func _plan(number: int) -> FloorPlan:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = number
	return FloorPlan.make(rng, 11, [&"marks"] as Array[StringName], number % 2 == 0)


func _mission() -> void:
	var room: Node = BUNKER.instantiate()
	_director = room.get_node("Director")
	_director.rng.seed = 5
	add_child_autofree(room)
	_squad = _director.squad
	await wait_physics_frames(2)
	for agent: AgentCube in _squad.members:
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)


## Uma sala vizinha da entrada, com este prêmio.
func _next_room(prize: FloorRoom.Prize) -> FloorRoom:
	var room: FloorRoom = _director.plan.rooms[_director.plan.neighbors(_director.plan.start)[0]]
	room.prize = prize
	RoomPrizes.label_doors(_director.map)
	return room


func _door_to(room: FloorRoom) -> FloorDoor:
	return _director.map.door_between(_director.plan.start, room.cell)


func test_toda_sala_de_luta_paga_e_gas_so_fora_do_caminho() -> void:
	var bad: int = 0
	var seen: Dictionary[FloorRoom.Prize, int] = {}
	for number: int in SEEDS:
		for room: FloorRoom in _plan(number).rooms.values():
			var fights: bool = room.kind in [FloorRoom.Kind.ROOM, FloorRoom.Kind.HALL]
			bad += int(fights != (room.prize != FloorRoom.Prize.NONE))
			bad += int(room.on_main and room.prize == FloorRoom.Prize.GAS)
			seen[room.prize] = seen.get(room.prize, 0) + 1
	assert_eq(bad, 0)
	for prize: FloorRoom.Prize in [
		FloorRoom.Prize.MONEY, FloorRoom.Prize.HEAL, FloorRoom.Prize.GAS
	]:
		assert_gt(seen.get(prize, 0) as int, SEEDS / 2)


func test_mesma_semente_promete_o_mesmo() -> void:
	var first: Array = _plan(4).rooms.values().map(func(r: FloorRoom) -> int: return r.prize)
	var again: Array = _plan(4).rooms.values().map(func(r: FloorRoom) -> int: return r.prize)
	assert_eq(first, again)


func test_porta_mostra_o_premio_apaga_depois_e_trancada_e_vermelha() -> void:
	await _mission()
	var room: FloorRoom = _next_room(FloorRoom.Prize.HEAL)
	var door: FloorDoor = _door_to(room)
	assert_eq(door.plate.kind, DoorSign.Kind.HEAL)
	assert_true(door.plate.visible)
	assert_eq(Color(door.light.albedo_color, 1.0), Color(GasFx.TECH, 1.0))
	door.seal(true)
	assert_eq(door.plate.kind, DoorSign.Kind.LOCK)
	door.seal(false)
	assert_eq(door.plate.kind, DoorSign.Kind.HEAL)
	_director.map.open_room(room.cell)
	assert_eq(door.plate.kind, DoorSign.Kind.HEAL, "vista, mas ainda não paga")
	_director.prizes.deliver(room.cell, Vector3.ZERO)
	assert_false(door.plate.is_lit())


func test_dinheiro_cresce_com_o_andar_e_vem_uma_vez() -> void:
	assert_eq(RoomPrizes.money_on(0), 35)
	assert_eq(RoomPrizes.money_on(1), 45)
	assert_eq(RoomPrizes.money_on(2), 55)
	await _mission()
	var room: FloorRoom = _next_room(FloorRoom.Prize.MONEY)
	_director.prizes.deliver(room.cell, _squad.player.global_position)
	_director.prizes.deliver(room.cell, _squad.player.global_position)
	await wait_physics_frames(60)
	assert_eq(_squad.player.wallet.money, 35)


func test_cura_a_equipe_toda_e_a_metade_sem_convenio() -> void:
	await _mission()
	for agent: AgentCube in _squad.members:
		agent.damageable.health = 20.0
	_director.prizes.deliver(_next_room(FloorRoom.Prize.HEAL).cell, Vector3.ZERO)
	for agent: AgentCube in _squad.members:
		assert_almost_eq(agent.damageable.health, 60.0, 0.01)
	ContractBoard.read({"risks": ["clinic", "crowd", "dark"], "signed": "hunt"})
	_director.prizes.deliver(_next_room(FloorRoom.Prize.HEAL).cell, Vector3.ZERO)
	assert_almost_eq(_squad.player.damageable.health, 80.0, 0.01)


func test_gas_vai_para_quem_tem_menos() -> void:
	await _mission()
	_squad.members[3].gas.state.uses_left = 1
	_squad.members[1].gas.state.uses_left = 2
	_director.prizes.deliver(_next_room(FloorRoom.Prize.GAS).cell, Vector3.ZERO)
	assert_eq(_squad.members[3].gas.state.uses_left, 2)
	assert_eq(_squad.members[1].gas.state.uses_left, 2)
	for agent: AgentCube in _squad.members:
		agent.gas.state.uses_left = 3
	_director.prizes.deliver(_next_room(FloorRoom.Prize.GAS).cell, Vector3.ZERO)
	assert_eq(_squad.player.gas.state.uses_left, 4, "todos cheios: vai para quem joga")


func test_so_o_ultimo_mutante_da_sala_paga() -> void:
	await _mission()
	var room: FloorRoom = _next_room(FloorRoom.Prize.HEAL)
	_director.map.open_room(room.cell)
	var here: Array[EnemyCube] = []
	for enemy: EnemyCube in _director._home:
		if _director._home[enemy] == room.cell:
			here.append(enemy)
	assert_gt(here.size(), 0)
	for i: int in here.size():
		assert_eq(room.prize, FloorRoom.Prize.HEAL)
		here[i].life.finish()
	assert_eq(room.prize, FloorRoom.Prize.NONE)
