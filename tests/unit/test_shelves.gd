extends GutTest
## O que as prateleiras da base vendem: habilidades por nível, treino, número e equipamento.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _tree: SkillTree = SkillTree.load_tree()
var _agent: AgentCube


func before_each() -> void:
	Session.clear()
	_agent = AGENT.instantiate()
	_agent.is_player = false
	_agent.tag = "1F"
	add_child_autofree(_agent)


func after_each() -> void:
	Session.clear()


func _looks(rows: Array[ShopRow]) -> Array[ShopRow.Look]:
	var found: Array[ShopRow.Look] = []
	for row: ShopRow in rows:
		found.append(row.look())
	return found


func test_um_caminho_por_coluna_e_um_nivel_por_fileira() -> void:
	var paths: Array[SkillPath] = _tree.of_number(1)
	var rows: Array[ShopRow] = SkillShelf.rows(_agent.skills.learned, paths)
	assert_eq(rows.size(), 9)
	for i: int in rows.size():
		assert_eq(rows[i].title, paths[i % 3].display_name)
		assert_eq(rows[i].level, i / 3 + 1)
		assert_eq(rows[i].effect, paths[i % 3].effect)
	assert_eq(rows[0].state, "1 ponto")


func test_so_o_proximo_nivel_de_cada_caminho_esta_a_venda() -> void:
	var learned: SkillSet = _agent.skills.learned
	var paths: Array[SkillPath] = _tree.of_number(1)
	learned.points = 2
	assert_true(SkillShelf.learn(learned, paths, 1))
	var sale: ShopRow.Look = ShopRow.Look.SALE
	var locked: ShopRow.Look = ShopRow.Look.LOCKED
	var owned: ShopRow.Look = ShopRow.Look.OWNED
	assert_eq(
		_looks(SkillShelf.rows(learned, paths)),
		[sale, owned, sale, locked, sale, locked, locked, locked, locked] as Array[ShopRow.Look]
	)
	assert_false(SkillShelf.learn(learned, paths, 1), "o que já tem não se compra de novo")
	assert_false(SkillShelf.learn(learned, paths, 7), "nem se pula um nível")
	assert_eq(learned.points, 1)
	assert_true(SkillShelf.learn(learned, paths, 4))
	assert_eq(learned.level(paths[1].id), 2)


func test_sem_ponto_o_proximo_nivel_fica_caro_e_nao_vende() -> void:
	var learned: SkillSet = _agent.skills.learned
	learned.points = 0
	var paths: Array[SkillPath] = _tree.of_number(1)
	assert_eq(SkillShelf.rows(learned, paths)[0].look(), ShopRow.Look.DEAR)
	assert_false(SkillShelf.learn(learned, paths, 0))
	assert_eq(learned.level(paths[0].id), 0)


func test_o_treino_gasta_os_pontos_dele() -> void:
	var learned: SkillSet = _agent.skills.learned
	learned.training = 1
	var basics: Array[SkillPath] = _tree.basics()
	var rows: Array[ShopRow] = SkillShelf.rows(learned, basics)
	assert_eq(rows.size(), 12, "quatro atributos, três níveis")
	assert_eq(rows[0].state, "1 treino")
	assert_true(SkillShelf.learn(learned, basics, 2))
	assert_eq(learned.training, 0)
	assert_eq(learned.points, _tree.start_points)
	assert_eq(SkillShelf.purse(learned, basics), "0 treinos")
	assert_eq(SkillShelf.purse(learned, _tree.of_number(1)), "1 ponto")


func test_todo_nivel_diz_quanto_da() -> void:
	for path: SkillPath in _tree.paths:
		var seen: Array[String] = []
		for level: int in range(1, path.values.size() + 1):
			var gain: String = path.gain_text(level)
			assert_ne(gain, "", path.display_name)
			assert_false(gain.contains("{"), path.display_name)
			assert_does_not_have(seen, gain, "%s: cada nível dá mais" % path.display_name)
			seen.append(gain)
	assert_eq(_tree.find(&"damage").gain_text(2), "+16% de dano")
	assert_eq(_tree.find(&"health").gain_text(1), "+12 de vida")
	assert_eq(_tree.find(&"jam").gain_text(2), "Paralisa por 1,5 s")


func test_o_armario_troca_de_numero_e_guarda_o_anterior() -> void:
	var rows: Array[ShopRow] = LockerShelf.numbers(_agent)
	assert_eq(rows.size(), 5)
	assert_eq(rows[0].look(), ShopRow.Look.OWNED, "o número de agora")
	assert_eq(rows[1].look(), ShopRow.Look.SALE)
	_agent.skills.learned.learn(_tree.find(&"formation"))
	assert_false(LockerShelf.become(_agent, 0), "já é ele")
	assert_true(LockerShelf.become(_agent, 3))
	assert_eq(_agent.tag, "4F")
	assert_eq(LockerShelf.numbers(_agent)[0].state, "", "o 1 gastou o ponto dele")
	assert_eq(LockerShelf.numbers(_agent)[1].state, "1 ponto", "recruta chega com um")
	assert_true(LockerShelf.become(_agent, 0))
	assert_eq(_agent.skills.learned.level(&"formation"), 1, "o 1 não esqueceu")


func test_o_armario_so_veste_o_que_e_da_equipe() -> void:
	var gears: Array[GearData] = GearData.load_all()
	assert_eq(LockerShelf.gears(_agent).size(), gears.size())
	assert_eq(LockerShelf.gears(_agent)[0].look(), ShopRow.Look.LOCKED)
	_agent.wallet.money = 999
	assert_false(LockerShelf.wear(_agent, 0), "o armário não vende")
	assert_eq(_agent.wallet.money, 999)
	Session.wear(_agent, gears[0])
	Session.wear(_agent, gears[1])
	var paid: int = _agent.wallet.money
	assert_eq(LockerShelf.gears(_agent)[1].look(), ShopRow.Look.OWNED, "vestido")
	assert_eq(LockerShelf.gears(_agent)[0].look(), ShopRow.Look.SALE)
	assert_true(LockerShelf.wear(_agent, 0))
	assert_eq(_agent.skills.gear, gears[0].id)
	assert_eq(_agent.wallet.money, paid, "vestir não custa")


func test_todo_numero_tem_papel_e_o_que_faz() -> void:
	for number: int in range(1, 6):
		var role: RoleData = RoleData.of_number(number)
		assert_eq(role.number, number)
		assert_ne(role.display_name, "")
		assert_ne(role.effect, "")


func test_todo_cartao_tem_figura() -> void:
	var ids: Array[StringName] = [ShopRow.RESTOCK_IMAGE]
	for item: ShopItem in (load("res://data/shop.tres") as ShopData).items:
		ids.append(item.prop)
	for gear: GearData in GearData.load_all():
		ids.append(gear.id)
	for path: SkillPath in _tree.paths:
		ids.append(path.id)
	for number: int in range(1, 6):
		ids.append(RoleData.of_number(number).image)
	for id: StringName in ids:
		assert_true(ResourceLoader.exists(ShopCard.PICTURE % id), "figura de %s" % id)
		var how: ConfigFile = ConfigFile.new()
		how.load(ShopCard.PICTURE % id + ".import")
		assert_true(how.get_value("params", "mipmaps/generate", false), "%s serrilha pequena" % id)
