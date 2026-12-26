extends GutTest
## O menu para o jogo, volta de onde estava e não prende ninguém.

const PAD: int = 6

var _menu: GameMenu


func before_each() -> void:
	Party.clear()
	Party.main_pad = Pilot.NO_DEVICE
	_menu = GameMenu.new()
	add_child_autofree(_menu)


func after_each() -> void:
	_menu.close()
	Party.clear()
	Party.main_pad = Pilot.NO_DEVICE


func _press(device: int, button: JoyButton) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	event.pressed = true
	Party.notice(event)
	_menu._input(event)


func _buttons() -> Array[String]:
	var texts: Array[String] = []
	for child: Node in _menu._list.get_children():
		if child is Button:
			texts.append((child as Button).text)
	return texts


func test_abre_para_e_fecha() -> void:
	_menu.open()
	assert_true(get_tree().paused)
	assert_true(_menu.visible)
	assert_has(_buttons(), "Continuar")
	assert_does_not_have(_buttons(), "Desistir da missão", "no clube não há missão")
	_menu.close()
	assert_false(get_tree().paused)
	assert_false(GameMenu.is_open)


func test_agente_abre_o_inventario_so_na_missao() -> void:
	_menu.open()
	assert_does_not_have(_buttons(), "Agente", "no clube não há equipe")
	_menu.close()
	var player: AgentCube = load("res://agents/agent_cube.tscn").instantiate()
	player.tag = "1F"
	add_child_autofree(player)
	_menu.squad = Squad.new()
	_menu.squad.data = load("res://data/squad.tres")
	_menu.squad.brain = load("res://data/brain.tres")
	add_child_autofree(_menu.squad)
	_menu.squad.assemble(player)
	_menu.open()
	assert_has(_buttons(), "Agente")
	_menu._to_inventory()
	assert_false(GameMenu.is_open, "o menu dá lugar ao inventário")
	assert_true(InventoryScreen.is_open)
	assert_true(get_tree().paused)
	var table: KitTable = (_menu.get_node("Inventory") as InventoryScreen).table()
	assert_eq(table.agent, player)
	var body: String = player.gas.state.body.display_name
	assert_eq(table.item(&"bodytype").title, "Corpo " + body)
	assert_eq(table.item(&"power").title, "?", "o poder ainda não foi usado")


func test_nao_solta_uma_pausa_que_nao_e_dele() -> void:
	get_tree().paused = true
	_menu.open()
	_menu.close()
	assert_true(get_tree().paused, "o foco da mutação continua")
	get_tree().paused = false


func test_voltar_sai_da_pagina_e_depois_do_menu() -> void:
	_menu.open()
	_menu.go(_menu.options_page)
	assert_has(_buttons(), "Voltar")
	_menu.back()
	assert_true(_menu.visible)
	_menu.back()
	assert_false(_menu.visible)


func test_start_do_dono_abre_e_o_de_quem_chega_nao() -> void:
	_press(PAD, JOY_BUTTON_START)
	assert_false(_menu.visible, "controle novo quer entrar")
	_press(PAD, JOY_BUTTON_A)
	_press(PAD, JOY_BUTTON_START)
	assert_true(_menu.visible, "agora ele é o controle do dono")


func test_online_mostra_o_erro_do_codigo() -> void:
	_menu.open()
	_menu.go(_menu.online_page)
	_menu._code = "XX"
	_menu._join()
	assert_eq(Online.live.notice, "Código errado")
	Online.live.notice = ""


func test_volume_muda_o_canal() -> void:
	var buses: Dictionary[String, StringName] = {"music": &"Music", "interface": &"Interface"}
	for key: String in buses:
		var bus: int = AudioServer.get_bus_index(buses[key])
		var before: float = GameSettings.value(key)
		GameSettings._values[key] = 0.0
		GameSettings.apply()
		assert_true(AudioServer.is_bus_mute(bus), key)
		assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Effects")), key)
		GameSettings._values[key] = before
		GameSettings.apply()
		assert_false(AudioServer.is_bus_mute(bus), key)
