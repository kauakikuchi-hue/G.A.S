extends GutTest
## Clube, viagem entre mapas e fim da missão.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const LOCKER: String = "Base/Dorm/Spots/Locker1"
const GATE: String = "Base/Exit/Spots/Exit"
## Cada objeto que abre uma tela, e as partes dela.
const SCREENS: Dictionary[String, Array] = {
	"BarSpot": ["ITENS", "HABILIDADES DO 1"],
	LOCKER: ["AGENTES", "EQUIPAMENTO"],
	"Base/Training/Spots/Training": ["TREINO"],
}


func after_each() -> void:
	Session.clear()
	get_tree().paused = false


func _agent() -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	add_child_autofree(agent)
	return agent


func _lobby() -> Lobby:
	var lobby: Lobby = LOBBY.instantiate()
	add_child_autofree(lobby)
	return lobby


func _hand(lobby: Lobby) -> Interactor:
	for node: Node in lobby.get_children():
		if node is Interactor:
			return node as Interactor
	return null


## Chega no objeto e aperta o botão dele, como quem joga.
func _use(lobby: Lobby, spot: String) -> ShopScreen:
	var player: AgentCube = lobby.get_node("Player")
	player.global_position = (lobby.get_node(spot) as Node3D).global_position
	await wait_physics_frames(3)
	_hand(lobby).tap()
	await wait_physics_frames(2)
	return lobby.get_node_or_null("ShopScreen") as ShopScreen


func _shut(screen: ShopScreen) -> void:
	screen.queue_free()
	await wait_process_frames(2)


func test_sessao_leva_numero_dinheiro_gas_e_melhoria() -> void:
	var before: AgentCube = _agent()
	before.become("4F")
	before.wallet.add(70)
	before.shot.set_reload_time(0.75)
	before.gas.request()
	var power: GasPower = before.gas.state.power
	Session.store(before)
	var after: AgentCube = _agent()
	Session.restore(after)
	assert_eq(after.tag, "4F")
	assert_eq(after.shot.magazine.data.display_name, "Rifle de assalto")
	assert_eq(after.shot.magazine.reload_time, 0.75)
	assert_eq(after.wallet.money, 70)
	assert_eq(after.gas.state.power, power)
	assert_eq(after.gas.state.uses_left, 3, "usos voltam entre missões")
	assert_eq(after.damageable.max_health, 85.0, "vida máxima perdida continua")
	assert_eq(after.damageable.health, 85.0)


func test_sem_sessao_o_agente_fica_como_a_cena() -> void:
	var agent: AgentCube = _agent()
	Session.restore(agent)
	assert_eq(agent.tag, "1A")


func test_clube_comeca_na_equipe_f_e_ninguem_luta() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	assert_eq(player.tag, "1F")
	assert_false(player.gas.can_process())
	assert_false(player.shot.can_process())
	assert_gt(lobby.find_children("*", "Patron", true, false).size(), 15)


func test_ninguem_precisa_ficar_em_cima_de_nada() -> void:
	var lobby: Lobby = _lobby()
	assert_gt(lobby.find_children("*", "InteractSpot", true, false).size(), 5)
	for spot: Node in get_tree().get_nodes_in_group(InteractSpot.GROUP):
		var objects: Array[Node3D] = (spot as InteractSpot).objects
		assert_gt(InteractGlow.meshes_of(objects).size(), 0, "%s acende algo" % spot.name)


func test_cada_objeto_abre_a_sua_tela() -> void:
	var lobby: Lobby = _lobby()
	for spot: String in SCREENS:
		var screen: ShopScreen = await _use(lobby, spot)
		assert_not_null(screen, spot)
		if screen == null:
			continue
		var titles: Array = screen._parts.map(func(part: ShopPart) -> String: return part.title)
		assert_eq(titles, SCREENS[spot], spot)
		assert_true(get_tree().paused, "o jogo espera")
		await _shut(screen)
		assert_false(get_tree().paused, "e volta")


func test_o_elevador_leva_a_missao() -> void:
	var lobby: Lobby = _lobby()
	var gate: InteractSpot = lobby.get_node(GATE)
	var goes: Array = gate.used.get_connections().map(
		func(link: Dictionary) -> StringName: return (link["callable"] as Callable).get_method()
	)
	assert_eq(goes, [&"_start_mission"])
	assert_eq(gate.title, "BUNKER")
	assert_string_contains(gate.note, "$ ")


func test_o_vestiario_vira_qualquer_numero() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	var seen: Array[String] = []
	for number: int in [2, 5, 3, 4, 1]:
		var screen: SelectScreen = SelectScreen.open(lobby, player)
		screen.table.obey({0: SelectCode.confirm(number)} as Dictionary[int, int])
		screen._part(true)
		seen.append(player.tag)
		screen.queue_free()
		await wait_process_frames(2)
	assert_eq(seen, ["2F", "5F", "3F", "4F", "1F"] as Array[String])


func test_o_barman_vende_e_veste_o_equipamento() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	var gear: GearData = GearData.find(GearShelf.on_sale(Lobby.CLUB_SHOP.offers)[0])
	player.wallet.money = gear.price - 1
	assert_true(lobby.gear_rows()[0].is_dear)
	assert_false(lobby.wear(0))
	player.wallet.money = gear.price
	var screen: ShopScreen = await _use(lobby, "BarSpot")
	screen.choose(0)
	assert_eq(player.wallet.money, 0)
	assert_eq(player.skills.gear, gear.id)
	assert_eq(lobby.gear_rows()[0].state, "com o %d" % player.number())
	screen.choose(0)
	assert_eq(player.wallet.money, 0, "não paga de novo")
	await _shut(screen)


func test_o_barman_vende_a_habilidade_do_numero() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	player.skills.learned.points = 1
	await wait_process_frames(2)
	assert_eq((lobby.get_node("BarSpot") as InteractSpot).note, "1 ponto", "o aviso já conta")
	var screen: ShopScreen = await _use(lobby, "BarSpot")
	screen.turn_part(1)
	assert_eq(screen._purse.text, "1 ponto")
	screen.choose(2)
	assert_eq(player.skills.learned.level(&"morale"), 1)
	assert_eq(screen._purse.text, "0 pontos")
	screen.choose(0)
	assert_eq(player.skills.learned.level(&"formation"), 0, "sem ponto não leva")
	await _shut(screen)


func test_a_estante_do_clube_e_sorteada_e_muda_a_cada_missao() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	var first: Array[StringName] = GearShelf.on_sale(2).duplicate()
	assert_eq(first.size(), 2)
	assert_eq(GearShelf.on_sale(2), first, "entrar e sair do clube não troca nada")
	assert_eq(lobby.gear_rows().size(), 4, "as duas, a finalização e a troca")
	Session.finish_mission(player, true, 0)
	assert_eq(GearShelf.ids, [] as Array[StringName], "missão feita, sorteio novo")


func test_trocar_a_estante_do_clube_custa_cada_vez_mais() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	var first: Array[StringName] = GearShelf.on_sale(2).duplicate()
	var price: int = Lobby.CLUB_SHOP.restock_price
	player.wallet.money = price - 1
	assert_false(lobby.wear(3), "sem dinheiro ele não troca")
	assert_eq(GearShelf.ids, first)
	player.wallet.money = price * 2 + Lobby.CLUB_SHOP.restock_step
	assert_true(lobby.wear(3))
	for id: StringName in GearShelf.ids:
		assert_does_not_have(first, id, "primeiro o que ainda não apareceu")
	assert_true(lobby.wear(3))
	assert_eq(player.wallet.money, 0)


func test_o_barman_vende_a_finalizacao_e_cada_numero_usa_a_sua() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	var blow: FinisherData = FinisherData.find(&"coronha")
	assert_gt(blow.price, GearData.find(GearData.SHOCK).price, "enfeite custa mais que equipamento")
	assert_eq(player.finish.finisher.id, FinisherData.FIRST)
	player.wallet.money = blow.price - 1
	assert_true(lobby.gear_rows()[2].is_dear)
	assert_false(lobby.wear(2))
	player.wallet.money = blow.price
	assert_true(lobby.wear(2))
	assert_eq(player.wallet.money, 0)
	assert_eq(player.finish.finisher, blow)
	# Comprada a primeira, dá para voltar ao tiro, de graça, e pegar a coronhada de novo.
	var titles: Array[String] = []
	for row: ShopRow in lobby.gear_rows():
		titles.append(row.title)
	assert_eq(titles.slice(2, 4), ["Tiro", "Coronhada"] as Array[String])
	assert_false(lobby.wear(3), "já está em uso")
	assert_true(lobby.wear(2))
	assert_eq(player.finish.finisher.id, FinisherData.FIRST)
	assert_true(lobby.wear(3))
	Session.swap_number(player, 2)
	assert_eq(player.finish.finisher.id, FinisherData.FIRST, "o 2 usa a dele")
	Session.swap_number(player, 1)
	assert_eq(player.finish.finisher, blow)
	var run: Dictionary = Session.export_run()
	Session.import_run(JSON.parse_string(JSON.stringify(run)))
	Session.restore_member(player)
	assert_eq(player.finish.finisher, blow, "vai no arquivo da run")
	Session.clear()
	assert_false(FinisherShelf.owns(blow.id))


func test_da_para_chegar_em_cada_objeto() -> void:
	var lobby: Lobby = _lobby()
	var player: AgentCube = lobby.get_node("Player")
	await wait_physics_frames(3)
	for spot: String in SCREENS.keys() + [GATE]:
		var pos: Vector3 = (lobby.get_node(spot) as Node3D).global_position
		var ray: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
		var box: BoxShape3D = BoxShape3D.new()
		box.size = Vector3(0.8, 0.8, 0.8)
		ray.shape = box
		ray.transform.origin = pos + Vector3.UP * 0.6
		ray.collision_mask = 1
		var hits: Array = player.get_world_3d().direct_space_state.intersect_shape(ray)
		assert_eq(hits.size(), 0, "%s livre" % spot)
		player.global_position = pos
		await wait_physics_frames(3)
		assert_eq(_hand(lobby).spot, lobby.get_node(spot), "%s acende" % spot)


func test_ultima_onda_e_queda_encerram_a_missao() -> void:
	var room: Node = (load("res://levels/test_room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	var player: AgentCube = room.get_node("Player")
	await wait_until(func() -> bool: return director.alive_count() > 0, 3.0)
	director.wave = director.data.mission_waves
	var hit: AttackData = AttackData.new()
	hit.damage = 9999.0
	hit.hitstop_frames = 0
	for node: Node in room.get_children():
		if node is EnemyCube:
			(node.get_node("Damageable") as Damageable).take_hit(hit, Vector3.ZERO, Vector3.ZERO)
			(node as EnemyCube).life.finish()
	assert_true(director.leaving)
	director.leaving = false
	player.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_false(director.leaving, "a equipe continua sem o jogador")
	for ally: AgentCube in (room.get_node("Squad") as Squad).members:
		ally.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_true(director.leaving)
	assert_false(director.won)
	assert_eq(director.alive_count(), 0)
