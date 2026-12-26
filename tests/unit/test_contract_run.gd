extends GutTest
## O contrato dentro da missão: os riscos, a testemunha e o tonel.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")
const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const HEAVY: AttackData = preload("res://data/attack_enemy_crush.tres")
const LIGHT: AttackData = preload("res://data/attack_enemy_shot.tres")
const ORDER: Array[StringName] = [&"hunt", &"witness", &"barrel"]

var _director: BunkerDirector
var _squad: Squad


func before_each() -> void:
	Session.clear()


func after_each() -> void:
	Session.clear()
	Party.clear()
	PathGrid.current = null
	get_tree().paused = false


func _sign(job: StringName, risk: String = "routine") -> void:
	var risks: Array[String] = [risk]
	for other: ContractRisk in ContractBoard.RISKS:
		if other.id != StringName(risk) and risks.size() < 3:
			risks.append(other.id)
	# O risco pedido fica no papel assinado.
	var at: int = ORDER.find(job)
	risks[0] = risks[at]
	risks[at] = risk
	ContractBoard.read({"risks": risks, "signed": String(job)})


## Monta a missão no andar pedido, sem mutantes e sem a IA andando.
func _mission(floor_index: int) -> void:
	var room: Node = BUNKER.instantiate()
	_director = room.get_node("Director")
	_director.rng.seed = 5
	add_child_autofree(room)
	_squad = _director.squad
	await wait_physics_frames(2)
	if floor_index > 0:
		_director.start_floor(floor_index)
	for agent: AgentCube in _squad.members:
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
	await wait_physics_frames(1)


func _agent(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _hit(who: Damageable, attack: AttackData) -> void:
	who.take_hit(attack, Vector3.RIGHT, who.body().global_position, 0.01)


func test_sem_contrato_a_missao_e_a_de_sempre() -> void:
	await _mission(1)
	assert_null(_director.contract.barrel)
	assert_null(_director.contract.ties)
	assert_eq(_director.contract.text(), "")
	assert_eq(ContractRun.receipt(true), "")


func test_casa_cheia_sobe_um_degrau() -> void:
	await _mission(0)
	var room: FloorRoom = _director.plan.rooms[_director.plan.neighbors(_director.plan.start)[0]]
	var groups: PackedStringArray = _director.data_now().groups
	var level: Callable = func() -> int:
		_director._home.clear()
		_director._devoured = false
		_director.rng.seed = 21
		_director._fill_room(room)
		var made: String = ""
		for enemy: EnemyCube in _director._home:
			for letter: String in BunkerDirector.ENEMIES:
				if BunkerDirector.ENEMIES[letter].resource_path == enemy.scene_file_path:
					made += letter
		return groups.find(made)
	var calm: int = level.call()
	assert_gt(calm, -1)
	_sign(&"hunt", "crowd")
	assert_eq(level.call() as int, calm + 1)


func test_sem_luz_comeca_no_escuro_e_o_gerador_resolve_de_vez() -> void:
	_sign(&"hunt", "dark")
	await _mission(0)
	assert_false(_director._power)
	var out: Array[Mishap] = _director.mishaps.filter(
		func(mishap: Mishap) -> bool: return mishap is MishapBlackout
	)
	assert_eq(out.size(), 1)
	assert_true(out[0].station.enabled, "dá para ligar o gerador")
	out[0].station._finish()
	assert_true(_director._power)
	for cell: Vector2i in _director.plan.rooms:
		if cell != _director.plan.exit:
			_director.map.open_room(cell)
	assert_true(_director._power, "o vilão não corta a luz duas vezes")
	_director.start_floor(1)
	assert_true(_director._power, "só o andar 1")


func test_sem_convenio_cura_a_metade() -> void:
	await _mission(0)
	var agent: AgentCube = _agent(2)
	agent.damageable.health = 10.0
	_director._rest(40.0)
	assert_almost_eq(agent.damageable.health, 50.0, 0.01)
	_sign(&"hunt", "clinic")
	agent.damageable.health = 10.0
	_director._rest(40.0)
	assert_almost_eq(agent.damageable.health, 30.0, 0.01)


func test_sala_do_servico_fica_fora_do_caminho() -> void:
	_sign(&"witness")
	await _mission(1)
	assert_false(_director.plan.room_with(&"witness").on_main)
	assert_false(_director.contract.shown_cell() in _director.plan.rooms, "ninguém a viu ainda")


func _free_witness() -> Witness:
	_sign(&"witness", "crowd")
	await _mission(1)
	var ties: Station = _director.contract.ties
	_director.map.open_room(FloorMap.cell_of(ties.global_position))
	for enemy: EnemyCube in _director._home:
		enemy.queue_free()
	_director._home.clear()
	_squad.player.global_position = ties.spot.global_position
	await wait_physics_frames(2)
	ties.start(_squad.player)
	await wait_physics_frames(int(ties.hold_frames) + 4)
	return _director.contract.witness


func test_testemunha_solta_segue_a_equipe() -> void:
	var witness: Witness = await _free_witness()
	assert_not_null(witness)
	assert_true(witness.life.is_in_group(Damageable.GROUP), "os mutantes a veem")
	assert_eq(witness.life.team, Damageable.Team.AGENT)
	var goal: Vector3 = FloorMap.center_of(FloorMap.cell_of(witness.global_position))
	_squad.player.global_position = _director.map.grid.free_spot(goal, goal + Vector3(1, 0, 1))
	var before: float = witness.global_position.distance_to(_squad.player.global_position)
	await wait_physics_frames(150)
	var after: float = witness.global_position.distance_to(_squad.player.global_position)
	assert_lt(after, before)
	assert_lt(after, Witness.DATA.witness_far + 0.3)


func test_testemunha_abre_a_porta_do_caminho_dela() -> void:
	var witness: Witness = await _free_witness()
	var here: Vector2i = FloorMap.cell_of(witness.global_position)
	var next: Vector2i = _director.plan.neighbors(here)[0]
	var door: FloorDoor = _director.map.door_between(here, next)
	door.unlock()
	assert_false(door.is_open())
	var inward: Vector3 = (FloorMap.center_of(here) - door.global_position).normalized()
	witness.global_position = door.global_position + inward * 1.5
	_director.map.watch_doors([], _director.contract.walker())
	assert_true(door.is_open())


func test_testemunha_viva_no_elevador_cumpre() -> void:
	await _free_witness()
	_director.start_floor(2)
	assert_true(ContractBoard.done)
	assert_eq(ContractRun.receipt(true), "TESTEMUNHA: $ 90 + 1 TREINO")
	assert_null(_director.contract.witness, "ela fica no elevador")


func test_testemunha_morta_ou_presa_nao_cumpre_nem_perde_a_missao() -> void:
	var witness: Witness = await _free_witness()
	var texts: Array[String] = []
	_director.announced.connect(func(text: String) -> void: texts.append(text))
	_hit(witness.life, LIGHT)
	assert_lt(witness.life.health, witness.life.max_health)
	witness.life.finish()
	await wait_physics_frames(3)
	assert_eq(texts, ["TESTEMUNHA CALADA"] as Array[String])
	assert_eq(_director.stage, BunkerDirector.Stage.EXPLORE)
	_director.start_floor(2)
	assert_false(ContractBoard.done)
	assert_eq(ContractRun.receipt(true), "TESTEMUNHA: NÃO ENTREGUE")


func test_equipe_nao_fere_a_testemunha() -> void:
	var witness: Witness = await _free_witness()
	witness.life.take_hit(HEAVY, Vector3.RIGHT, witness.global_position, 1.0, _squad.player)
	assert_eq(witness.life.health, witness.life.max_health)


func test_testemunha_entra_na_sala_que_fecha() -> void:
	var witness: Witness = await _free_witness()
	_director.map.open_room(_director.plan.exit)
	_director._shut_in(_director.plan.exit)
	assert_eq(FloorMap.cell_of(witness.global_position), _director.plan.exit)


func _barrel() -> GasBarrel:
	_sign(&"barrel", "clinic")
	await _mission(1)
	var barrel: GasBarrel = _director.contract.barrel
	_squad.player.global_position = barrel.global_position
	barrel.take(_squad.player)
	return barrel


func _is_free_ground(barrel: GasBarrel) -> bool:
	return not _director.map.grid.is_blocked(PathGrid.tile_of(barrel.global_position))


func test_quem_carrega_anda_devagar_e_nao_luta() -> void:
	var barrel: GasBarrel = await _barrel()
	var who: AgentCube = _squad.player
	assert_true(barrel.is_carried())
	assert_true(barrel._spot.serves(who))
	assert_false(barrel._spot.serves(_agent(2)), "só quem leva solta")
	assert_eq(who.burden, GasBarrel.DATA.barrel_speed)
	assert_eq(who.get_node("Attack").process_mode, Node.PROCESS_MODE_DISABLED)
	assert_eq(who.get_node("Shot").process_mode, Node.PROCESS_MODE_DISABLED)
	barrel._on_used(who)
	assert_false(barrel.is_carried())
	assert_eq(who.burden, 1.0)
	assert_eq(who.get_node("Attack").process_mode, Node.PROCESS_MODE_INHERIT)
	assert_eq(who.get_node("Shot").process_mode, Node.PROCESS_MODE_INHERIT)


func test_tonel_cai_com_quem_carrega() -> void:
	var barrel: GasBarrel = await _barrel()
	_squad.player.damageable.finish()
	await wait_physics_frames(2)
	assert_false(barrel.is_carried())
	assert_true(_is_free_ground(barrel))


func test_tonel_cai_na_troca_de_agente() -> void:
	var barrel: GasBarrel = await _barrel()
	var old: AgentCube = _squad.player
	_squad.control.take_number(3)
	await wait_physics_frames(2)
	assert_false(barrel.is_carried())
	assert_eq(old.burden, 1.0)
	assert_eq(old.get_node("Shot").process_mode, Node.PROCESS_MODE_INHERIT, "a IA volta a atirar")


func test_so_golpe_forte_derruba_o_tonel() -> void:
	var barrel: GasBarrel = await _barrel()
	_hit(_squad.player.damageable, LIGHT)
	assert_true(barrel.is_carried())
	_hit(_squad.player.damageable, HEAVY)
	assert_false(barrel.is_carried())


func test_tonel_cai_sempre_em_chao_livre_da_sala() -> void:
	var barrel: GasBarrel = await _barrel()
	var bad: int = 0
	for room: FloorRoom in _director.plan.rooms.values():
		for x: float in range(-8, 9):
			for z: float in range(-8, 9):
				var at: Vector3 = FloorMap.center_of(room.cell) + Vector3(x, 0.0, z)
				var spot: Vector3 = barrel.landing(at)
				var tile: Vector2i = PathGrid.tile_of(spot) - room.cell * FloorMap.CELL
				var inside: bool = Rect2i(1, 1, 15, 15).has_point(tile)
				var free: bool = not _director.map.grid.is_blocked(PathGrid.tile_of(spot))
				bad += int(not inside or not free)
	assert_eq(bad, 0)


func test_tonel_no_elevador_cumpre_e_da_gas_na_hora() -> void:
	var barrel: GasBarrel = await _barrel()
	for agent: AgentCube in _squad.members:
		agent.gas.state.uses_left = 1
	_squad.player.gas.state.uses_left = 3
	_squad.player.global_position = FloorMap.center_of(_director.plan.exit)
	await wait_physics_frames(2)
	assert_eq(barrel.cell(), _director.plan.exit)
	_director.start_floor(2)
	assert_true(ContractBoard.done)
	assert_eq(_agent(2).gas.state.uses_left, 2)
	assert_eq(_squad.player.gas.state.uses_left, 4, "quem está cheio não perde o prêmio")
	assert_eq(_squad.player.burden, 1.0, "chega embaixo de mãos livres")
	assert_eq(ContractRun.receipt(true), "TONEL: $ 56")


func test_descer_sem_o_tonel_nao_perde_a_missao() -> void:
	var barrel: GasBarrel = await _barrel()
	barrel.drop()
	_director.start_floor(2)
	assert_false(ContractBoard.done)
	assert_eq(_squad.player.gas.state.uses_left, 3)
	assert_eq(_director.contract.text(), "TONEL: FICOU")
	assert_eq(_director.stage, BunkerDirector.Stage.EXPLORE)
	assert_eq(ContractBoard.pay(true), 0)
