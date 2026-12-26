extends GutTest
## A HUD em cartões: cada informação num lugar só, e nada em cima de nada.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const ROOM: PackedScene = preload("res://levels/test_room.tscn")

var _squad: Squad
var _hud: CombatHud
var _own: OwnCard


func before_each() -> void:
	Session.clear()
	Party.clear()
	var room: Node = ROOM.instantiate()
	add_child_autofree(room)
	(room.get_node("WaveDirector") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	_squad = room.get_node("Squad")
	_hud = room.get_node("CombatHud")
	_own = _hud.get_node("Own")
	await wait_physics_frames(2)


func after_each() -> void:
	Session.clear()
	Party.clear()


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _card(number: int) -> AllyCard:
	for card: AllyCard in _hud.allies():
		if card.agent() == _member(number):
			return card
	return null


func _knock(agent: AgentCube) -> void:
	agent.damageable.take_hit(
		load("res://data/attack_sniper.tres"), Vector3.FORWARD, Vector3.ZERO, 50.0
	)


func test_minha_vida_aparece_em_numero_com_a_parte_que_o_gas_tirou() -> void:
	var life: Damageable = _own.agent().damageable
	assert_eq(_own.life_text(), "100")
	assert_eq(_own.limit_text(), "/100")
	life.health = 85.4
	assert_eq(_own.life_text(), "86", "um fio de vida nunca aparece como zero")
	_own.agent().gas.state.max_fraction = 0.8
	life.set_max_fraction(0.8)
	assert_eq(_own.limit_text(), "/80")
	assert_almost_eq(_own.limit(), 0.8, 0.001)
	assert_almost_eq(_own.part(), life.health / 100.0, 0.001, "a barra inteira é a vida de recruta")


func test_meu_numero_e_meu_grau() -> void:
	assert_eq(_own.number_text(), str(_own.agent().number()))
	assert_eq(_own.grade_text(), _own.agent().tag.substr(1))


func test_poder_do_gas_fica_escondido_ate_o_primeiro_uso() -> void:
	var state: GasState = _own.agent().gas.state
	assert_eq(_own.uses(), state.settings.uses_per_mission)
	assert_eq(_own.power_text(), "?")
	state.use()
	assert_eq(_own.uses(), state.settings.uses_per_mission - 1)
	assert_eq(_own.power_text(), state.power.display_name.to_upper())


func test_doenca_vira_etiqueta() -> void:
	assert_eq(_own.disease_text(), "")
	_own.agent().gas.state.disease = load("res://data/disease_tremor.tres")
	assert_eq(_own.disease_text(), "TREMOR")


func test_arma_e_desenho_e_municao_e_numero() -> void:
	for number: int in range(1, Squad.SIZE + 1):
		_squad.control.take_number(number)
		var mag: WeaponMagazine = _own.agent().shot.magazine
		assert_eq(_own.number_text(), str(number))
		assert_not_null(mag.data.figure, mag.data.display_name)
		mag.rounds = 7
		assert_eq(_own.ammo_text(), "7")
		assert_eq(_own.magazine_text(), "/%d" % mag.data.magazine_size)
		assert_eq(_own.reserve_text(), "+%d" % mag.reserve if mag.reserve >= 0 else "")


func test_cada_aliado_tem_o_seu_cartao() -> void:
	var numbers: Array[int] = []
	for card: AllyCard in _hud.allies():
		numbers.append(card.agent().number())
	assert_eq(numbers, [2, 3, 4, 5] as Array[int])
	_member(4).damageable.health = 62.0
	assert_almost_eq(_card(4).part(), 0.62, 0.001)
	_squad.control.take_number(3)
	numbers.clear()
	for card: AllyCard in _hud.allies():
		numbers.append(card.agent().number())
	assert_eq(numbers, [1, 2, 4, 5] as Array[int], "quem eu comando sai da fila")


func test_aliado_caido_mostra_os_segundos_que_restam() -> void:
	assert_eq(_card(3).seconds(), -1)
	_knock(_member(3))
	assert_true(_member(3).is_down())
	var clock: DownClock = _squad.clock_of(_member(3))
	clock.left = 821
	assert_eq(_card(3).seconds(), 14)
	clock.give_up()
	assert_eq(_card(3).seconds(), -1)
	assert_true(_card(3).is_lost())


func test_cruz_do_medico_enche_enquanto_espera() -> void:
	assert_eq(_card(5).ability_part(), 1.0)
	(_member(5).get_node("Ability") as AgentAbility)._start_wait(600.0)
	await wait_physics_frames(3)
	assert_between(_card(5).ability_part(), 0.0, 0.2)
	assert_eq(_card(2).ability_part(), -1.0, "quem não cura não tem cruz")


func test_ordem_escrita_e_formacao_desenhada() -> void:
	var tag: OrderTag = _hud.get_node("Order")
	assert_eq(tag.order_text(), "SEGUIR")
	_squad.orders.give(SquadOrders.Kind.DEFEND)
	assert_eq(tag.order_text(), "DEFENDER")
	for file: String in ["fan", "line", "turtle", "attack", "ambush", "counter"]:
		var data: FormationData = load("res://data/formation_%s.tres" % file)
		var dots: PackedVector2Array = OrderTag.dots(data)
		assert_eq(dots.size(), 5, file + ": o líder e os quatro")
		for dot: Vector2 in dots:
			assert_true(Rect2(Vector2.ZERO, OrderTag.PICTURE).grow(0.1).has_point(dot), file)
	var fan: PackedVector2Array = OrderTag.dots(load("res://data/formation_fan.tres"))
	var line: PackedVector2Array = OrderTag.dots(load("res://data/formation_line.tres"))
	assert_ne(fan, line)


func test_tocar_no_cartao_troca_de_agente() -> void:
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	touch.pressed = true
	touch.position = _card(4).get_global_rect().get_center()
	_card(4)._input(touch)
	assert_eq(_squad.player.number(), 4)


func test_andar_e_dinheiro_ficam_no_alto() -> void:
	_own.agent().wallet.money = 120
	_hud.set_place("ANDAR 1")
	await wait_process_frames(2)
	assert_eq((_hud.get_node("Money") as Label).text, "$ 120")
	assert_eq((_hud.get_node("Place") as Label).text, "ANDAR 1")
	for name: String in ["Money", "Place"]:
		assert_lt((_hud.get_node(name) as Control).position.y, 160.0, name)


## Um andar menor que o espaço do mapa fica no canto, sem sobra em cima nem à direita.
func test_mapa_encosta_no_canto() -> void:
	var cells: Array[Vector2i] = [Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, 2), Vector2i(2, 2)]
	var right: float = 0.0
	var top: float = INF
	for cell: Vector2i in cells:
		var box: Rect2 = Minimap.box_of(cell, cells)
		assert_true(Rect2(Vector2.ZERO, Minimap.SPACE).encloses(box), str(cell))
		right = maxf(right, box.end.x)
		top = minf(top, box.position.y)
	assert_almost_eq(right, Minimap.SPACE.x, Minimap.GAP)
	assert_almost_eq(top, 0.0, 0.01)


## 1280 por 720, 1920 por 1080 e 2400 por 1080 na escala da tela base.
func test_nada_se_sobrepoe() -> void:
	for screen: Vector2 in [Vector2(1152, 648), Vector2(1440, 648), Vector2(1152, 864)]:
		for touch: bool in [false, true]:
			var places: Dictionary[StringName, Rect2] = HudLayout.places(
				screen, touch, Vector2(115, 69)
			)
			var who: String = "%s toque %s" % [screen, touch]
			var names: Array[StringName] = places.keys()
			assert_gt(names.size(), 9, who)
			for i: int in names.size():
				var box: Rect2 = places[names[i]]
				assert_true(
					Rect2(Vector2.ZERO, screen).encloses(box),
					"%s sai da tela: %s" % [names[i], who]
				)
				for k: int in range(i + 1, names.size()):
					assert_false(
						box.intersects(places[names[k]]),
						"%s em cima de %s: %s" % [names[i], names[k], who]
					)


## Com toque, a base é dos polegares: o analógico à esquerda e os botões à direita.
func test_com_toque_os_cartoes_vao_para_o_alto() -> void:
	var places: Dictionary[StringName, Rect2] = HudLayout.places(
		Vector2(1440, 648), true, Vector2(115, 69)
	)
	for name: StringName in places:
		if name != &"Radio":
			assert_lt(places[name].end.y, 324.0, name)
	# O rádio aberto fica no meio da base, entre os dois polegares.
	assert_almost_eq(places[&"Radio"].get_center().x, 720.0, 1.0)
