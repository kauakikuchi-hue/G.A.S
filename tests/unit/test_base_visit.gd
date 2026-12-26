extends GutTest
## A base no jogo de verdade: convidados, passos, festa e o que a missão deixou escrito nela.

const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const PAD: int = 6
## O bar, o vão da porta do Hall e o meio do Hall, no chão do mapa.
const IN_BAR: Vector3 = Vector3(-5.0, 0.0, -6.0)
const HALL_DOOR: Vector3 = Vector3(-5.0, 0.0, -10.9)
const IN_HALL: Vector3 = Vector3(-6.0, 0.0, -13.0)


func before_each() -> void:
	Session.clear()
	Party.clear()


func after_each() -> void:
	Online.live = null
	Party.clear()
	Session.clear()
	get_tree().paused = false


func _lobby() -> Lobby:
	var lobby: Lobby = LOBBY.instantiate() as Lobby
	add_child_autofree(lobby)
	return lobby


func _player(lobby: Lobby) -> AgentCube:
	return lobby.get_node("Player") as AgentCube


func _guest(lobby: Lobby) -> AgentCube:
	return (lobby.get_node("Party") as LobbyParty).body_of(Party.guests[0])


func _apart(lobby: Lobby) -> float:
	return _guest(lobby).global_position.distance_to(_player(lobby).global_position)


func _spot(lobby: Lobby, path: String) -> InteractSpot:
	return lobby.get_node("Base/" + path) as InteractSpot


func test_convidado_na_mesma_tela_nao_fica_para_tras() -> void:
	Party.join(PAD)
	var lobby: Lobby = _lobby()
	await wait_physics_frames(3)
	assert_has(_player(lobby).camera.companions, _guest(lobby), "a câmera abre para os dois")
	_player(lobby).global_position = _spot(lobby, "Exit/Spots/Exit").global_position
	await wait_physics_frames(3)
	assert_lt(_apart(lobby), 3.0, "o dono da tela foi longe: o convidado vai junto")


func test_convidado_na_mesma_tela_nao_passa_do_limite() -> void:
	Party.join(PAD)
	var lobby: Lobby = _lobby()
	await wait_physics_frames(3)
	var body: AgentCube = _guest(lobby)
	body.global_position = _player(lobby).global_position + Vector3(SquadParty.LEASH + 1.0, 0, 0)
	await wait_physics_frames(2)
	assert_eq(body.leash, Vector3.RIGHT, "para lá ele não anda mais")


func test_quem_joga_pela_rede_anda_pela_base_por_conta_propria() -> void:
	Party.join_remote(1)
	var lobby: Lobby = _lobby()
	await wait_physics_frames(3)
	_player(lobby).global_position = _spot(lobby, "Exit/Spots/Exit").global_position
	await wait_physics_frames(3)
	assert_gt(_apart(lobby), SquadParty.LOST, "cada um tem a sua câmera")
	assert_eq(_guest(lobby).leash, Vector3.ZERO)
	assert_eq(_player(lobby).camera.companions, [] as Array[Node3D])


func test_convidado_que_entra_ao_lado_da_parede_nasce_do_lado_de_dentro() -> void:
	var lobby: Lobby = _lobby()
	var room: BaseRoom = lobby.get_node("Base/Bar") as BaseRoom
	_player(lobby).global_position = Vector3(room.area().end.x - 0.5, 0.0, 0.5)
	await wait_physics_frames(3)
	for device: int in range(PAD, PAD + Party.MAX_GUESTS):
		Party.join(device)
	await wait_physics_frames(3)
	for pilot: Pilot in Party.guests:
		var body: AgentCube = (lobby.get_node("Party") as LobbyParty).body_of(pilot)
		assert_true(room.holds(body.global_position), "convidado %d na sala" % pilot.slot)


func test_convidado_mexe_nos_brinquedos_mas_nao_nas_telas() -> void:
	Party.join(PAD)
	var lobby: Lobby = _lobby()
	await wait_physics_frames(3)
	var body: AgentCube = _guest(lobby)
	var hands: Array[Node] = lobby.get_node("Party").get_children().filter(
		func(node: Node) -> bool: return node is Interactor
	)
	assert_eq(hands.size(), 1)
	if hands.is_empty():
		return
	var toy: InteractSpot = _spot(lobby, "Bar/Spots/Darts")
	_player(lobby).global_position = toy.global_position + Vector3(2.5, 0.0, 0.0)
	body.global_position = toy.global_position
	await wait_physics_frames(3)
	assert_eq((hands[0] as Interactor).spot, toy, "dardos para todos")
	var locker: InteractSpot = _spot(lobby, "Dorm/Spots/Locker1")
	_player(lobby).global_position = locker.global_position + Vector3(0.0, 0.0, 3.0)
	body.global_position = locker.global_position
	await wait_physics_frames(3)
	assert_ne((hands[0] as Interactor).spot, locker, "o armário é de quem abriu a sala")


func test_o_passo_soa_como_o_piso_da_sala() -> void:
	var lobby: Lobby = _lobby()
	var base: HomeBase = lobby.get_node("Base") as HomeBase
	var player: AgentCube = _player(lobby)
	assert_eq(base.ground_at(player.global_position), &"step_wood", "o bar é de madeira")
	assert_eq(base.ground_at(_spot(lobby, "Exit/Spots/Exit").global_position), &"step")
	assert_eq(base.ground_at(_spot(lobby, "Dorm/Spots/Locker1").global_position), &"step_wood")
	assert_eq(base.ground_at(Vector3(500.0, 0.0, 500.0)), &"step", "corredor é concreto")


func test_a_promocao_faz_a_base_comemorar() -> void:
	var lobby: Lobby = _lobby()
	lobby._pending_letter = "E"
	lobby.promote()
	for node: Node in lobby.find_children("*", "Patron", true, false):
		assert_gt((node as Patron)._cheer_left, 0.0, "%s comemora" % node.name)


func test_o_memorial_conta_os_enterrados_da_carreira() -> void:
	Session.buried = 4
	var lobby: Lobby = _lobby()
	var board: Memorial = lobby.find_children("*", "Memorial", true, false)[0] as Memorial
	assert_string_contains(board.spot.note, "4")


func test_a_porta_do_elevador_mostra_a_missao_e_o_saco_os_treinos() -> void:
	var lobby: Lobby = _lobby()
	_player(lobby).skills.learned.training = 2
	await wait_process_frames(2)
	assert_string_contains(_spot(lobby, "Exit/Spots/Exit").note, "$ ")
	assert_eq(_spot(lobby, "Training/Spots/Training").note, "2 treinos")


## Quantas placas de troféu estão na tela, com a letra e o fundo.
func _plates(lobby: Lobby) -> int:
	var on: int = 0
	for node: Node in lobby.find_children("*", "TrophyStand", true, false):
		on += int((node.get_node("Plate") as Node3D).visible)
	return on


## Põe o agente no lugar e espera a placa terminar de crescer ou de sumir.
func _walk_to(body: AgentCube, point: Vector3) -> void:
	body.global_position = point
	await wait_seconds(TrophyStand.PLATE_TIME * 2.0)


## Ela fica de frente para a câmera: vista do bar, parece um cartão solto por cima do dinheiro.
func test_a_placa_do_trofeu_so_aparece_para_quem_esta_no_hall() -> void:
	var lobby: Lobby = _lobby()
	await _walk_to(_player(lobby), IN_BAR)
	assert_eq(_plates(lobby), 0, "do bar, nada do Hall flutua na tela")
	await _walk_to(_player(lobby), HALL_DOOR)
	assert_eq(_plates(lobby), 13, "no vão da porta já se lê")
	await _walk_to(_player(lobby), IN_HALL)
	assert_eq(_plates(lobby), 13)
	await _walk_to(_player(lobby), IN_BAR)
	assert_eq(_plates(lobby), 0, "saiu do Hall, some de novo")


func test_a_placa_nao_aparece_por_quem_joga_em_outra_maquina() -> void:
	Party.join_remote(1)
	var lobby: Lobby = _lobby()
	await wait_physics_frames(3)
	var net: Online = autofree(Online.new())
	net._playing = true
	Online.live = net
	await _walk_to(_player(lobby), IN_BAR)
	await _walk_to(_guest(lobby), IN_HALL)
	assert_eq(_plates(lobby), 0, "quem está no Hall joga em outra tela")
	net.slot = 1
	await wait_seconds(TrophyStand.PLATE_TIME * 2.0)
	assert_eq(_plates(lobby), 13, "na máquina dele, aparecem")


## Fora as placas do Hall, texto na base é pintura no chão ou letreiro preso na parede.
func test_nenhum_outro_texto_fica_de_frente_para_a_camera() -> void:
	var lobby: Lobby = _lobby()
	for node: Node in lobby.get_node("Base").find_children("*", "Label3D", true, false):
		var words: Label3D = node as Label3D
		assert_eq(words.billboard, BaseMaterial3D.BILLBOARD_DISABLED, words.text)
		if words.get_node("../..") is TrophyStand:
			continue
		var out: Vector3 = words.global_basis.z.normalized().abs()
		assert_gt(out[out.max_axis_index()], 0.999, "solto: %s" % words.text)
