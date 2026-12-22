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


func test_nao_solta_uma_pausa_que_nao_e_dele() -> void:
	get_tree().paused = true
	_menu.open()
	_menu.close()
	assert_true(get_tree().paused, "o foco da mutação continua")
	get_tree().paused = false


func test_voltar_sai_da_pagina_e_depois_do_menu() -> void:
	_menu.open()
	_menu.go(_menu._options_page)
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
	_menu.go(_menu._online_page)
	_menu._code = "XX"
	_menu._join()
	assert_eq(Online.live.notice, "Código errado")
	Online.live.notice = ""


func test_volume_muda_o_canal() -> void:
	var before: float = GameSettings.value("music")
	GameSettings._values["music"] = 0.0
	GameSettings.apply()
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
	GameSettings._values["music"] = before
	GameSettings.apply()
	assert_false(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")))
