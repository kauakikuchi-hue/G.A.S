extends GutTest
## O trabalho num objeto da sala: quem começa, quem continua, quem não sabe e o que o objeto mostra.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")
const HOME: String = "res://data/work/"

var _director: BunkerDirector
var _squad: Squad
var _player: AgentCube
var _at: Vector3


func before_each() -> void:
	Session.clear()
	var room: Node = BUNKER.instantiate()
	_director = room.get_node("Director")
	_director.rng.seed = 5
	add_child_autofree(room)
	await wait_physics_frames(2)
	_squad = _director.squad
	_player = _squad.player
	_at = FloorMap.center_of(_director.plan.start)
	for agent: AgentCube in _squad.members:
		agent.set_physics_process(false)
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
		agent.global_position = _at + Vector3(-6.0, 0.0, -6.0 + agent.number())


func after_each() -> void:
	Input.action_release(Interactor.ACTION)
	Session.clear()


func _agent(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _kind(number: int, frames: float) -> WorkKind:
	var kind: WorkKind = (load(HOME + "gerador.tres") as WorkKind).duplicate()
	kind.number = number
	kind.frames = frames
	return kind


func _put(number: int, frames: float = 1000.0) -> Station:
	var station: Station = Station.new().setup(_squad, _kind(number, frames))
	station.put(_director.map, _at)
	return station


func _press() -> void:
	Input.action_press(Interactor.ACTION)
	await wait_physics_frames(2)
	Input.action_release(Interactor.ACTION)
	await wait_physics_frames(2)


func test_a_ia_do_numero_certo_trabalha_sem_ninguem_apertar_nada() -> void:
	var station: Station = _put(3)
	_agent(2).global_position = station.spot.global_position
	await wait_physics_frames(5)
	assert_eq(station.progress(), 0.0, "o 2 não sabe")
	_agent(3).global_position = station.spot.global_position
	await wait_physics_frames(5)
	assert_gt(station.progress(), 0.0)


func test_a_pessoa_aperta_uma_vez_e_segue_enquanto_esta_perto() -> void:
	var station: Station = _put(1)
	_player.global_position = station.spot.global_position
	await wait_physics_frames(10)
	assert_eq(station.progress(), 0.0, "parar perto não basta")
	await _press()
	await wait_physics_frames(10)
	var done: float = station.progress()
	assert_gt(done, 0.0, "um aperto só, sem segurar")
	await wait_physics_frames(10)
	assert_gt(station.progress(), done)
	_player.global_position = _at + Vector3(-6.0, 0.0, 6.0)
	await wait_physics_frames(3)
	done = station.progress()
	await wait_physics_frames(10)
	assert_lt(station.progress(), done, "longe, o trabalho volta aos poucos")
	_player.global_position = station.spot.global_position
	await wait_physics_frames(3)
	done = station.progress()
	await wait_physics_frames(5)
	assert_lte(station.progress(), done, "de volta, precisa apertar de novo")


func test_sem_numero_so_uma_pessoa_comeca() -> void:
	var station: Station = _put(0)
	for number: int in [2, 3, 4, 5]:
		_agent(number).global_position = station.spot.global_position
	await wait_physics_frames(10)
	assert_eq(station.progress(), 0.0, "aliado em formação não liga o gerador sem querer")
	_player.global_position = station.spot.global_position
	await wait_physics_frames(2)
	await _press()
	assert_gt(station.progress(), 0.0)


func test_quem_nao_sabe_nao_ve_o_botao() -> void:
	var station: Station = _put(4)
	_player.global_position = station.spot.global_position
	await wait_physics_frames(3)
	assert_false(station.spot.serves(_player), "é trabalho do 4")
	assert_null(_squad.hands.of(_player).spot)
	assert_true(station.spot.serves(_agent(4)))


func test_com_o_numero_certo_no_chao_qualquer_um_faz_devagar() -> void:
	var station: Station = _put(4)
	_agent(4).damageable.health = 1.0
	_agent(4).damageable.take_hit(load("res://data/attack_poison.tres"), Vector3.ZERO, _at, 50.0)
	assert_true(_agent(4).is_down())
	_player.global_position = station.spot.global_position
	await wait_physics_frames(2)
	assert_true(station.spot.serves(_player))
	station.start(_player)
	await wait_physics_frames(20)
	var slow: float = station.progress() * station.hold_frames
	assert_between(slow, 20.0 * Station.SLOW * 0.7, 20.0 * Station.SLOW * 1.3)


func test_assumir_quem_ja_trabalhava_nao_para_o_trabalho() -> void:
	var station: Station = _put(3)
	_agent(3).global_position = station.spot.global_position
	await wait_physics_frames(5)
	assert_true(_squad.control.take(_agent(3)))
	var done: float = station.progress()
	await wait_physics_frames(10)
	assert_gt(station.progress(), done)


## A mesma tecla faz a mecânica do número. Perto do objeto, ela é do objeto.
func test_a_tecla_e_do_objeto_ou_da_habilidade_nunca_dos_dois() -> void:
	var station: Station = _put(1)
	var before: FormationData = _squad.formation()
	_player.global_position = station.spot.global_position
	await wait_physics_frames(2)
	await _press()
	assert_true(station.is_busy())
	assert_eq(_squad.formation(), before, "apertou para o objeto")
	await _press()
	assert_ne(_squad.formation(), before, "trabalhando, a tecla volta a ser a dele")
	assert_true(station.is_busy(), "e o trabalho segue")
	before = _squad.formation()
	_player.global_position = _at + Vector3(-6.0, 0.0, 6.0)
	await wait_physics_frames(2)
	await _press()
	assert_ne(_squad.formation(), before, "longe de tudo, também")


func test_o_botao_segue_quem_a_pessoa_controla() -> void:
	var station: Station = _put(4)
	_agent(4).global_position = station.spot.global_position + Vector3(0.0, 0.0, 1.3)
	await wait_physics_frames(2)
	assert_null(_squad.hands.of(_player).spot)
	_squad.control.take(_agent(4))
	await wait_physics_frames(3)
	assert_eq(_squad.hands.of(_agent(4)).spot, station.spot)


func test_convidado_tem_a_mao_dele() -> void:
	var station: Station = _put(2)
	var pilot: Pilot = Party.join_remote(1)
	await wait_physics_frames(2)
	var guest: AgentCube = _squad.party.agent_of(pilot)
	assert_eq(guest.number(), 2)
	guest.global_position = station.spot.global_position
	await wait_physics_frames(3)
	var hand: Interactor = _squad.hands.of(guest)
	assert_eq(hand.spot, station.spot, "trabalho da missão é de todos")
	hand.tap()
	await wait_physics_frames(3)
	assert_true(station.is_busy())
	Party.clear()
	await wait_physics_frames(3)
	assert_false(is_instance_valid(hand), "saiu da partida")


func test_o_objeto_mostra_o_quanto_falta() -> void:
	assert_eq(LampStrip.lit(0.0), 0)
	assert_eq(LampStrip.lit(0.19), 0)
	assert_eq(LampStrip.lit(0.2), 1)
	assert_eq(LampStrip.lit(0.99), 4)
	assert_eq(LampStrip.lit(1.0), 5)
	var station: Station = _put(3, 60.0)
	var wheel: Node3D = station.prop.parts[0]
	var before: Basis = wheel.basis
	_agent(3).global_position = station.spot.global_position
	watch_signals(station)
	await wait_physics_frames(30)
	assert_ne(wheel.basis, before, "a parte dele se mexe")
	assert_eq(LampStrip.lit(station.progress()), 2)
	await wait_physics_frames(40)
	assert_signal_emit_count(station, "done", 1)
	assert_true(station.is_finished())
	assert_true(is_instance_valid(station.prop), "pronto, o objeto continua na sala")
	assert_false(station.spot.serves(_agent(3)))


func test_o_objeto_e_solido_e_a_ia_da_a_volta() -> void:
	var station: Station = _put(3)
	var grid: PathGrid = _director.map.grid
	assert_true(station.place.fits)
	for tile: Vector2i in station.place.squares():
		assert_true(grid.is_blocked(tile))
	assert_false(grid.is_blocked(PathGrid.tile_of(station.spot.global_position)))
	assert_not_null(station.body)
	var tiles: Array[Vector2i] = station.place.squares()
	station.free()
	for tile: Vector2i in tiles:
		assert_false(grid.is_blocked(tile), "sem ele, o chão volta")


func test_a_ia_e_chamada_so_com_alguem_por_perto() -> void:
	var station: Station = _put(3)
	_player.global_position = _at + Vector3(300.0, 0.0, 0.0)
	await wait_physics_frames(3)
	assert_false(_squad.duties.has(3))
	_player.global_position = _at
	await wait_physics_frames(3)
	assert_eq(_squad.duties.get(3), station.spot.global_position)
	station.enabled = false
	await wait_physics_frames(3)
	assert_false(_squad.duties.has(3))


## Cada trabalho do jogo tem um objeto de verdade: alto o bastante para parar tiro, dentro dos
## quadrados dele e com nome curto.
func test_todo_trabalho_tem_o_seu_objeto() -> void:
	var files: PackedStringArray = DirAccess.get_files_at(HOME)
	assert_gt(files.size(), 10)
	for file: String in files:
		var kind: WorkKind = load(HOME + file.trim_suffix(".remap")) as WorkKind
		assert_not_null(kind, file)
		assert_between(kind.title.length(), 3, 24, file)
		assert_eq(kind.title, kind.title.to_upper(), file)
		if kind.model == null:
			continue
		var prop: WorkProp = WorkProp.make(kind)
		add_child_autofree(prop)
		var box: AABB = InteractGlow.box_of([prop] as Array[Node3D])
		assert_between(box.end.y, 1.0, 2.6, file)
		assert_almost_eq(box.position.y, 0.0, 0.03, file)
		var room: Vector3 = Vector3(kind.size.x, 0.0, kind.size.y) * 0.5
		for side: int in [0, 2]:
			assert_lt(box.end[side], room[side] + 0.12, "%s passa dos quadrados dele" % file)
			assert_gt(box.position[side], -room[side] - 0.12, file)
