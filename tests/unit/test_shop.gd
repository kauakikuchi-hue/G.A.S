extends GutTest
## Dinheiro, munição reserva, itens da loja, as ofertas e o botão que segue em frente.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _data: ShopData = load("res://data/shop.tres")
var _agent: AgentCube


func before_each() -> void:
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


func test_carteira_nao_gasta_o_que_nao_tem_e_herda_metade() -> void:
	var wallet: Wallet = Wallet.new()
	wallet.add(25)
	assert_false(wallet.spend(30))
	assert_eq(wallet.money, 25)
	wallet.inherit(0.5)
	assert_eq(wallet.money, 12)


func test_reserva_limita_a_recarga() -> void:
	var rifle: WeaponData = load("res://data/weapon_rifle.tres")
	var mag: WeaponMagazine = WeaponMagazine.new(rifle)
	mag.rounds = 0
	mag.reserve = 12
	assert_true(mag.start_reload())
	for i: int in rifle.reload_frames:
		mag.tick()
	assert_eq(mag.rounds, 12)
	assert_eq(mag.reserve, 0)
	assert_false(mag.start_reload(), "sem reserva não recarrega")


func test_bala_em_bala_para_quando_a_reserva_acaba() -> void:
	var sniper: WeaponData = load("res://data/weapon_sniper.tres")
	var mag: WeaponMagazine = WeaponMagazine.new(sniper)
	mag.rounds = 0
	mag.reserve = 2
	mag.start_reload()
	for i: int in sniper.reload_frames * 4:
		mag.tick()
	assert_eq(mag.rounds, 2)
	assert_false(mag.is_reloading())


func test_pistola_nao_gasta_reserva_nem_pede_municao() -> void:
	_agent.shot.magazine.rounds = 0
	assert_false(_item("ammo").is_useful(_agent))
	assert_true(_agent.shot.magazine.start_reload())


func test_cada_item_faz_o_que_diz() -> void:
	_agent.wallet.add(1000)
	_agent.become_number(4)
	_agent.shot.magazine.reserve = 3
	assert_true(ShopData.buy(_agent, _item("ammo")))
	assert_eq(_agent.shot.magazine.reserve, 90)
	_agent.damageable.health = 20.0
	assert_true(ShopData.buy(_agent, _item("medkit")))
	assert_eq(_agent.damageable.health, 60.0)
	assert_true(ShopData.buy(_agent, _item("fast_reload")))
	assert_eq(_agent.shot.magazine.reload_time, 0.75)
	_agent.gas.request()
	assert_true(ShopData.buy(_agent, _item("gas_capsule")))
	assert_eq(_agent.gas.state.uses_left, 3)
	assert_eq(_agent.damageable.max_health, 85.0)
	assert_true(ShopData.buy(_agent, _item("antidote")))
	assert_almost_eq(_agent.damageable.max_health, 100.0, 0.01)
	assert_eq(_agent.wallet.money, 1000 - 20 - 30 - 60 - 80 - 100)


func test_item_inutil_nao_cobra() -> void:
	_agent.wallet.add(100)
	assert_false(ShopData.buy(_agent, _item("medkit")), "vida cheia")
	assert_false(ShopData.buy(_agent, _item("antidote")), "nada perdido")
	assert_eq(_agent.wallet.money, 100)


func test_reforco_vale_ate_o_fim_da_missao_e_nao_soma_duas_vezes() -> void:
	_agent.wallet.add(1000)
	var life: float = _agent.damageable.max_health
	assert_true(ShopData.buy(_agent, _item("vest")))
	assert_eq(_agent.damageable.max_health, life + _item("vest").amount)
	assert_false(ShopData.buy(_agent, _item("vest")), "um colete por agente")
	assert_true(ShopData.buy(_agent, _item("piercing")))
	assert_eq(_agent.skills.value(&"pierce"), _item("piercing").amount)
	_agent.new_recruit()
	assert_eq(_agent.skills.value(&"pierce"), 0.0, "quem chega não herda o reforço")
	assert_eq(_agent.damageable.max_health, life)


func test_a_loja_sorteia_outra_coisa_a_cada_andar() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 5
	var team: Array[AgentCube] = [_agent]
	var seen: Dictionary[ShopItem, bool] = {}
	for i: int in 12:
		for item: ShopItem in _data.pick(team, rng):
			seen[item] = true
	assert_gt(seen.size(), _data.offers)


func test_ofertas_sao_uteis_e_diferentes() -> void:
	_agent.become_number(2)
	_agent.shot.magazine.reserve = 0
	_agent.damageable.health = 10.0
	_agent.gas.request()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	for i: int in 20:
		var offers: Array[ShopItem] = _data.pick([_agent] as Array[AgentCube], rng)
		assert_eq(offers.size(), 3)
		assert_true(offers[0] != offers[1] and offers[1] != offers[2] and offers[0] != offers[2])


## Só o botão do posto segue em frente: parar na frente dele não faz nada.
func test_a_saida_da_loja_espera_o_botao() -> void:
	_agent.set_physics_process(false)
	var shop: Shop = _shop(0)
	var hand: Interactor = Interactor.watch(self, _agent)
	autofree(hand)
	_agent.global_position = shop.way_out().global_position
	await wait_physics_frames(30)
	assert_true(shop.is_open(), "parado na frente do posto")
	assert_eq(hand.spot, shop.way_out())
	assert_eq(hand.spot.title, "ONDA 2")
	hand.tap()
	await wait_physics_frames(2)
	assert_false(shop.is_open())
	assert_null(hand.spot)


## Na missão o posto já está na sala e serve à loja de cada andar.
func test_a_loja_usa_o_posto_da_sala() -> void:
	var room: Node3D = Node3D.new()
	add_child_autofree(room)
	var post: ExitPost = ExitPost.new().setup()
	post.stand(room, WorkPlace.of_rect(Rect2i(24, 4, 1, 1), Vector2i.DOWN))
	assert_false(post.spot.enabled, "sem loja o elevador não vem")
	var shop: Shop = _shop(0)
	shop.close()
	for i: int in 2:
		shop.open(_agent, "DESCER", [], post)
		assert_eq(shop.way_out(), post.spot)
		assert_true(post.spot.enabled)
		post.spot.used.emit(_agent)
		assert_false(shop.is_open())
		assert_false(post.spot.enabled)
	assert_true(is_instance_valid(post))


func test_moedas_somam_o_valor_e_vem_no_fim_da_onda() -> void:
	_agent.set_physics_process(false)  # sem chão no teste, ele cairia para sempre
	Coin.drop(self, Vector3(9, 0, 0), 32, _agent)
	await wait_physics_frames(40)
	assert_eq(_agent.wallet.money, 0, "longe não pega")
	get_tree().call_group(Coin.GROUP, "rush")
	await wait_physics_frames(60)
	assert_eq(_agent.wallet.money, 32)


func test_cair_deixa_metade_e_tira_a_melhoria() -> void:
	_agent.wallet.add(50)
	_agent.shot.set_reload_time(0.75)
	var hit: AttackData = AttackData.new()
	hit.damage = 500.0
	hit.hitstop_frames = 0
	_agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	await wait_physics_frames(_agent.stats.respawn_frames + 4)
	assert_eq(_agent.wallet.money, 25)
	assert_eq(_agent.shot.reload_time, 1.0)


func test_loja_abre_no_fim_da_onda_e_segura_a_proxima() -> void:
	var room: Node = (load("res://levels/test_room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	var shop: Shop = room.get_node("Shop")
	await wait_until(func() -> bool: return director.alive_count() > 0, 3.0)
	assert_false(shop.is_open())
	var hit: AttackData = AttackData.new()
	hit.damage = 9999.0
	for node: Node in room.get_children():
		if node is EnemyCube:
			(node.get_node("Damageable") as Damageable).take_hit(hit, Vector3.ZERO, Vector3.ZERO)
			(node as EnemyCube).life.finish()
	assert_true(shop.is_open())
	await wait_physics_frames(director.data.pause_frames + 30)
	assert_eq(director.wave, 1, "espera o jogador")
	var pay: int = director.data.total_at(1) * 5
	assert_eq((room.get_node("Player") as AgentCube).wallet.money, pay)
	shop.close()
	await wait_physics_frames(director.data.pause_frames + 5)
	assert_eq(director.wave, 2)
