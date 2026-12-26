extends GutTest
## A abertura: o agente espera, as páginas do menu voltam para ela e jogar devolve o comando.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _player: AgentCube
var _menu: GameMenu
var _title: GameTitle


func before_each() -> void:
	_player = AGENT.instantiate() as AgentCube
	add_child_autofree(_player)
	_menu = GameMenu.new()
	add_child_autofree(_menu)
	_title = GameTitle.new().setup(_player, _menu)
	add_child_autofree(_title)


func after_each() -> void:
	_menu.close()


func test_o_agente_espera_a_escolha() -> void:
	assert_eq(_player.process_mode, Node.PROCESS_MODE_DISABLED)
	_title.leave()
	assert_eq(_player.process_mode, Node.PROCESS_MODE_INHERIT, "jogar devolve o comando")


func test_voltar_das_opcoes_cai_na_abertura() -> void:
	_menu.open_at(_menu.options_page)
	assert_false(_title._box.visible, "as escolhas saem de trás da página")
	_menu.back()
	assert_false(_menu.visible, "sem passar pela página de pausa")
	assert_true(_title._box.visible)
	assert_false(get_tree().paused)


func test_a_pausa_normal_continua_voltando_para_a_pausa() -> void:
	_menu.open_at(_menu.options_page)
	_menu.close()
	_menu.open()
	_menu.go(_menu.options_page)
	_menu.back()
	assert_true(_menu.visible, "aberto pelo Esc, voltar leva à página principal")
