extends GutTest
## O painel do cartão escolhido, com tudo o que o jogo vende: nenhum texto por cima do outro.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GOODS: ShopData = preload("res://data/shop.tres")
## A figura encolhe para dar lugar ao texto, mas continua grande.
const LEAST_ART: float = 120.0

var _detail: CardDetail


func before_each() -> void:
	Session.clear()
	_detail = CardDetail.new()
	_detail.size = ShopScreen.DETAIL.size
	add_child_autofree(_detail)


func after_each() -> void:
	Session.clear()


## Um cartão de cada coisa que aparece numa grade do jogo.
func _everything() -> Array[ShopRow]:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	add_child_autofree(agent)
	var tree: SkillTree = SkillTree.load_tree()
	var rows: Array[ShopRow] = SkillShelf.rows(agent.skills.learned, tree.basics())
	for number: int in range(1, 6):
		rows.append_array(SkillShelf.rows(agent.skills.learned, tree.of_number(number)))
	rows.append_array(LockerShelf.numbers(agent))
	rows.append_array(LockerShelf.gears(agent))
	for item: ShopItem in GOODS.items:
		rows.append(ShopRow.make(item.display_name, item.effect_text(), "$ 999", true, true))
	rows.append(ShopRow.fresh(20, true, true))
	return rows


func test_nada_fica_por_cima_de_nada() -> void:
	for row: ShopRow in _everything():
		for buyer: bool in [true, false]:
			_detail.put(row, buyer)
			var blocks: Array[Rect2] = _detail.blocks()
			for i: int in range(1, blocks.size()):
				assert_lte(
					blocks[i - 1].end.y, blocks[i].position.y, "%s, bloco %d" % [row.title, i]
				)
			assert_gte(blocks[0].size.y, LEAST_ART, "%s: a figura continua grande" % row.title)
			var has_button: bool = _detail.button().visible
			var floor_y: float = _detail.button().position.y if has_button else _detail.size.y
			assert_lte(blocks[-1].end.y, floor_y, "%s: o preço acima do botão" % row.title)


func test_quem_so_assiste_nao_ve_o_botao_nem_quem_ja_tem() -> void:
	var row: ShopRow = ShopRow.make("Kit", "Cura", "$ 5", true, true)
	_detail.put(row, true)
	assert_true(_detail.button().visible)
	assert_true(_detail.button().is_lit, "dá para levar agora")
	_detail.put(row, false)
	assert_false(_detail.button().visible)
	row.is_owned = true
	_detail.put(row, true)
	assert_false(_detail.button().visible)
