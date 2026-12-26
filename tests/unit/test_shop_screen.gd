extends GutTest
## O balcão do barman e a tela de compras.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

const FULL: ShopData = preload("res://data/shop.tres")

var _data: ShopData
var _agent: AgentCube


## Uma loja só com estes itens, para o sorteio não decidir o teste.
func _only(ids: Array[String]) -> void:
	_data = _data.duplicate()
	_data.items = []
	for id: String in ids:
		_data.items.append(_item(id))


func before_each() -> void:
	_data = FULL
	_only(["medkit", "boots", "filter"] as Array[String])
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)


func after_each() -> void:
	get_tree().paused = false


func _item(id: String) -> ShopItem:
	return load("res://data/item_%s.tres" % id) as ShopItem


func _shop(money: int) -> Shop:
	_agent.wallet.add(money)
	_agent.damageable.health = 10.0
	var shop: Shop = Shop.new()
	shop.data = _data
	shop.position = Vector3(20, 0, 0)
	add_child_autofree(shop)
	shop.open(_agent, "ONDA 2")
	return shop


func _row_of(shop: Shop, kind: ShopItem.Kind) -> int:
	for i: int in shop.offers().size():
		if shop.offers()[i].kind == kind:
			return i
	return -1


## A tela aberta e já aceitando escolhas.
func _screen(shop: Shop) -> ShopScreen:
	shop.browse()
	var screen: ShopScreen = shop.get_node("ShopScreen") as ShopScreen
	screen._age = ShopScreen.WARM_FRAMES + 1
	return screen


func test_so_o_botao_do_balcao_abre_a_tela() -> void:
	_agent.set_physics_process(false)
	var shop: Shop = _shop(30)
	var hand: Interactor = Interactor.watch(self, _agent)
	autofree(hand)
	_agent.global_position = shop.counter().global_position
	await wait_physics_frames(40)
	assert_false(ShopScreen.is_open, "parar na frente não basta")
	assert_eq(hand.spot, shop.counter())
	assert_gt(InteractGlow.meshes_of(shop.counter().objects).size(), 0, "o barman acende")
	hand.tap()
	await wait_physics_frames(2)
	assert_true(ShopScreen.is_open)
	assert_true(get_tree().paused, "o jogo espera")
	shop.close()
	await wait_process_frames(2)
	assert_false(ShopScreen.is_open)
	assert_false(get_tree().paused)


func test_a_tela_vende_uma_vez_e_continua_aberta() -> void:
	var shop: Shop = _shop(100)
	var screen: ShopScreen = _screen(shop)
	var at: int = _row_of(shop, ShopItem.Kind.HEAL)
	assert_true(shop.rows()[at].can_buy)
	screen.press(at)
	assert_eq(_agent.wallet.money, 70)
	assert_eq(_agent.damageable.health, 50.0)
	assert_eq(shop.rows()[at].state, "vendido")
	screen.press(at)
	assert_eq(_agent.wallet.money, 70, "o mesmo kit não sai duas vezes")
	assert_true(ShopScreen.is_open)


func test_sem_dinheiro_a_tela_nao_vende() -> void:
	var shop: Shop = _shop(29)
	var screen: ShopScreen = _screen(shop)
	var at: int = _row_of(shop, ShopItem.Kind.HEAL)
	assert_true(shop.rows()[at].is_dear)
	screen.press(at)
	assert_eq(_agent.wallet.money, 29)
	assert_eq(screen._speech.text, ShopScreen.DEAR)


func test_a_tecla_que_ja_vinha_apertada_nao_compra() -> void:
	var shop: Shop = _shop(100)
	var screen: ShopScreen = _screen(shop)
	screen._age = 0
	screen.press(_row_of(shop, ShopItem.Kind.HEAL))
	assert_eq(_agent.wallet.money, 100)


## O cartão não mostra número: quem aperta 3 para trocar de agente não pode gastar sem querer.
func test_as_teclas_1_a_5_valem_como_o_clique() -> void:
	var shop: Shop = _shop(100)
	var screen: ShopScreen = _screen(shop)
	var at: int = _row_of(shop, ShopItem.Kind.HEAL)
	for money: int in [100, 70]:
		Input.action_press(ShopScreen.PICKS[at])
		await wait_physics_frames(3)
		Input.action_release(ShopScreen.PICKS[at])
		await wait_physics_frames(2)
		assert_eq(screen._at, at)
		assert_eq(_agent.wallet.money, money, "a primeira só escolhe, a segunda leva")
	Input.action_press(ShopScreen.PICKS[-1])
	await wait_physics_frames(3)
	Input.action_release(ShopScreen.PICKS[-1])
	assert_eq(screen._leaving, 0, "a tecla sem cartão não fecha a loja")


func test_sair_da_tela_solta_o_jogo_e_a_loja_segue_aberta() -> void:
	var shop: Shop = _shop(0)
	var before: Array[ShopItem] = shop.offers()
	var screen: ShopScreen = _screen(shop)
	screen.press(shop.rows().size())
	await wait_physics_frames(ShopScreen.LEAVE_FRAMES + 3)
	assert_false(ShopScreen.is_open)
	assert_false(get_tree().paused)
	assert_true(shop.is_open())
	assert_eq(shop.offers(), before, "as ofertas não mudam ao voltar")


func test_no_online_so_as_escolhas_passam_com_a_tela_aberta() -> void:
	var mask: int = ShopScreen.pick_mask()
	assert_eq(mask & 1 << Pilot.ACTIONS.find(&"attack"), 0)
	for action: StringName in ShopScreen.PICKS:
		assert_ne(mask & 1 << Pilot.ACTIONS.find(action), 0)


func test_ver_outras_coisas_troca_tudo_e_encarece() -> void:
	_data = FULL
	var shop: Shop = _shop(200)
	var screen: ShopScreen = _screen(shop)
	var before: Array[ShopItem] = shop.offers()
	screen.press(before.size())
	assert_eq(_agent.wallet.money, 200 - _data.restock_price)
	var news: Array[ShopItem] = shop.offers()
	assert_true(news.any(func(item: ShopItem) -> bool: return not item in before))
	assert_true(ShopScreen.is_open, "ele continua atendendo")
	screen.press(news.size())
	assert_eq(_agent.wallet.money, 200 - _data.restock_price * 2 - _data.restock_step)
	shop.close()
	shop.open(_agent, "ONDA 3")
	assert_eq(shop.rows()[-1].state, "$ %d" % _data.restock_price, "andar novo, preço do começo")


func test_sem_novidade_ele_nao_cobra() -> void:
	var shop: Shop = _shop(200)
	assert_eq(shop.offers().size(), 3)
	assert_false(shop.restock())
	assert_eq(_agent.wallet.money, 200)
	assert_eq(shop.rows()[-1].state, "é só isso")


func test_sem_dinheiro_ele_nao_troca() -> void:
	_data = FULL
	var shop: Shop = _shop(_data.restock_price - 1)
	var before: Array[ShopItem] = shop.offers()
	assert_false(shop.restock())
	assert_eq(shop.offers(), before)


func test_toda_mercadoria_tem_modelo() -> void:
	for item: ShopItem in FULL.items:
		assert_true(ResourceLoader.exists(ShopFront.GOODS % item.prop), item.display_name)
	for gear: GearData in GearData.load_all():
		assert_true(ResourceLoader.exists(ShopFront.GOODS % gear.id), gear.display_name)
	for path: SkillPath in SkillTree.load_tree().paths:
		assert_true(ResourceLoader.exists(ShopFront.GOODS % path.id), path.display_name)
	assert_true(ResourceLoader.exists(ShopFront.GOODS % ShopRow.RESTOCK_IMAGE))


func test_o_barman_so_aparece_no_balcao() -> void:
	var shop: Shop = _shop(50)
	assert_not_null(shop._bar.front.barman)
	shop.browse()
	assert_true(shop._bar.front.barman.is_visible_in_tree(), "é ele no mapa, não uma foto")
	assert_eq(shop._screen.find_children("*", "SubViewport", true, false).size(), 0)
	assert_eq(shop._screen.find_children("*", "TextureRect", true, false).size(), 0)


func test_todo_item_diz_o_que_faz() -> void:
	_data = FULL
	for item: ShopItem in _data.items:
		assert_ne(item.effect_text(), "")
		assert_false(item.effect_text().contains("{"), item.display_name)


func test_o_balcao_so_fica_solido_sem_ninguem_em_cima() -> void:
	_agent.set_physics_process(false)
	var bar: BarSet = BarSet.new().setup([_agent] as Array[AgentCube])
	add_child_autofree(bar)
	_agent.global_position = Vector3.ZERO
	await wait_physics_frames(3)
	assert_false(bar.is_solid())
	_agent.global_position = Vector3(6, 0, 0)
	await wait_physics_frames(3)
	assert_true(bar.is_solid())


func test_o_balcao_espera_a_luta_acabar() -> void:
	_agent.set_physics_process(false)
	var shop: Shop = _shop(30)
	var hand: Interactor = Interactor.watch(self, _agent)
	autofree(hand)
	shop.wait_for_calm(true)
	_agent.global_position = shop.counter().global_position
	await wait_physics_frames(3)
	assert_null(hand.spot, "com mutante atacando, a tela não para o jogo")
	assert_true(shop.way_out().enabled, "descer continua livre")
	shop.wait_for_calm(false)
	await wait_physics_frames(3)
	assert_eq(hand.spot, shop.counter())


## A janela tem largura fixa, presa à direita: em notebook 16:10, tablet 4:3 e celular comprido,
## quem atende fica à mesma distância do meio e do mesmo tamanho que em 16:9.
func test_quem_atende_aparece_igual_em_qualquer_tela() -> void:
	var looks: Array[Vector2] = []
	for shape: Vector2i in [
		Vector2i(1152, 648), Vector2i(1152, 720), Vector2i(1152, 864), Vector2i(1440, 648)
	]:
		var view: SubViewport = SubViewport.new()
		view.size = shape
		add_child_autofree(view)
		var map: IsoCamera = IsoCamera.new()
		view.add_child(map)
		map.make_current()
		var bar: BarSet = BarSet.new().setup([] as Array[AgentCube])
		view.add_child(bar)
		bar.front.open()
		bar.front._camera._process(FrontCamera.TRAVEL)
		looks.append(_look(bar.front._camera, bar.front.global_position))
		bar.free()
		map.make_current()
		var agent: AgentCube = AGENT.instantiate()
		agent.is_player = false
		view.add_child(agent)
		var stage: AgentStage = AgentStage.new().setup(agent)
		view.add_child(stage)
		stage.open()
		for i: int in 90:
			map._physics_process(0.05)
		looks.append(_look(map, agent.global_position))
	for i: int in looks.size():
		assert_almost_eq(looks[i], looks[i % 2], Vector2.ONE * 3.0, "caso %d" % i)


## Quanto um corpo de um metro está fora do meio da tela, e a altura dele.
func _look(camera: Camera3D, foot: Vector3) -> Vector2:
	var low: Vector2 = camera.unproject_position(foot)
	var high: Vector2 = camera.unproject_position(foot + Vector3.UP)
	return Vector2(low.x - camera.get_viewport().get_visible_rect().size.x * 0.5, low.y - high.y)
