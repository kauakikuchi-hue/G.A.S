class_name Shop
extends Node3D
## Loja da run: o barman monta o balcão no fim do andar. Falar com ele abre a tela de compras; o
## botão do posto segue em frente.

## Direita e baixo da tela, na câmera isométrica.
const SCREEN_RIGHT: Vector3 = Vector3(0.7071, 0, -0.7071)
const SCREEN_DOWN: Vector3 = Vector3(0.7071, 0, 0.7071)
const POST_DISTANCE: float = 5.0
const BAR_DISTANCE: float = 2.8
## Do balcão até quem compra, e até onde dá para falar com o barman: o balcão é comprido.
const BUYER_AWAY: float = 0.9
const BAR_REACH: float = 2.1
## Meia largura do bar com quem está em volta dele.
const BAR_HALF: float = 2.6

@export var data: ShopData

var rng: RandomNumberGenerator = SimClock.dice()

var _agent: AgentCube
var _buyers: Array[AgentCube] = []
var _restocks: int = 0
var _offers: Array[ShopItem] = []
var _sold: Array[ShopItem] = []
var _bar: BarSet
var _counter: InteractSpot
var _exit: InteractSpot
## O posto da saída quando quem abriu a loja não tem um.
var _post: ExitPost
var _screen: ShopScreen


## Os quadrados que o bar ocupa com a loja aberta neste ponto, do fundo da estante até quem compra.
static func ground(middle: Vector3) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var back: float = -BAR_DISTANCE + BarSet.SHELF_AT - 0.6
	for tile: Vector2i in PathGrid.tiles_around(middle, 6.0):
		var from: Vector3 = PathGrid.center_of(tile) - middle
		var along: float = from.dot(SCREEN_DOWN)
		if absf(from.dot(SCREEN_RIGHT)) <= BAR_HALF and along >= back and along <= 0.6:
			found.append(tile)
	return found


func is_open() -> bool:
	return _exit != null


func offers() -> Array[ShopItem]:
	return _offers


## O botão do balcão, que abre a tela de compras.
func counter() -> InteractSpot:
	return _counter


## O botão que fecha a loja e segue em frente.
func way_out() -> InteractSpot:
	return _exit


## Os itens servem a alguém de `team`; quem compra é o agente controlado. Sem `post`, a loja traz o
## próprio posto de saída.
func open(
	agent: AgentCube, exit_title: String, team: Array[AgentCube] = [], post: ExitPost = null
) -> void:
	close()
	_agent = agent
	_buyers = [agent]
	if not team.is_empty():
		_buyers = team
	_offers = data.pick(_buyers, rng)
	_bar = BarSet.new().setup(_buyers)
	_bar.position = -SCREEN_DOWN * BAR_DISTANCE
	_bar.rotation.y = PI * 0.25
	add_child(_bar)
	_counter = InteractSpot.new()
	_counter.title = "BALCÃO"
	_counter.reach = BAR_REACH
	_counter.objects = [_bar.barman] as Array[Node3D]
	_counter.position = _bar.position + SCREEN_DOWN * (BarSet.COUNTER_AT + BUYER_AWAY)
	_counter.used.connect(browse.unbind(1))
	add_child(_counter)
	if post == null:
		_post = ExitPost.new().setup()
		var tile: Vector2i = PathGrid.tile_of(global_position + SCREEN_DOWN * POST_DISTANCE)
		_post.stand(self, WorkPlace.of_rect(Rect2i(tile, Vector2i.ONE), Vector2i.DOWN))
		_post.solidify()
	_exit = (post if post else _post).spot
	_exit.title = exit_title
	_exit.used.connect(_on_leave)
	_exit.enabled = true


## O jogador trocou de agente: as compras passam a ser para o novo.
func set_agent(agent: AgentCube) -> void:
	_agent = agent


## Com mutante atacando, o balcão não abre: a tela pararia o jogo no meio da luta.
func wait_for_calm(fighting: bool) -> void:
	if is_open():
		_counter.enabled = not fighting


func close() -> void:
	if is_instance_valid(_exit):
		_exit.enabled = false
		_exit.used.disconnect(_on_leave)
	for node: Node in [_bar, _counter, _post, _screen]:
		if is_instance_valid(node):
			node.queue_free()
	_bar = null
	_counter = null
	_exit = null
	_post = null
	_screen = null
	_offers = []
	_sold = []
	_buyers = []
	_restocks = 0


## Abre a tela do barman.
func browse() -> void:
	if is_instance_valid(_screen):
		return
	var purse: Callable = func() -> String: return "$ %d" % _money()
	var goods: ShopPart = ShopPart.make("BALCÃO", rows, buy, purse)
	_screen = ShopScreen.new().setup([goods] as Array[ShopPart], _bar.front)
	add_child(_screen)


func rows() -> Array[ShopRow]:
	var list: Array[ShopRow] = []
	for item: ShopItem in _offers:
		var sold: bool = item in _sold
		var useful: bool = not sold and item.is_useful(_agent)
		var state: String = "$ %d" % item.price
		if sold:
			state = "vendido"
		elif not useful:
			state = "o %d não precisa" % _agent.number()
		var pays: bool = _agent.wallet.money >= item.price
		var row: ShopRow = ShopRow.make(item.display_name, item.effect_text(), state, useful, pays)
		list.append(row.with_prop(item.prop, sold))
	var cost: int = data.restock_cost(_restocks)
	list.append(ShopRow.fresh(cost, data.has_more(_buyers, _offers), _money() >= cost))
	return list


## Vende a linha. A última não é mercadoria: troca o que está à venda.
func buy(index: int) -> bool:
	if index == _offers.size():
		return restock()
	var item: ShopItem = _offers[index]
	if item in _sold or not ShopData.buy(_agent, item):
		return false
	_sold.append(item)
	return true


## Paga para o barman tirar outras coisas da estante. Cada vez no mesmo andar sai mais caro.
func restock() -> bool:
	if not data.has_more(_buyers, _offers):
		return false
	if not _agent.wallet.spend(data.restock_cost(_restocks)):
		return false
	_restocks += 1
	_offers = data.pick(_buyers, rng, _offers)
	_sold = []
	return true


func _money() -> int:
	return _agent.wallet.money


func _on_leave(_who: AgentCube) -> void:
	close()
