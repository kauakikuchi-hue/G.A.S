extends GutTest
## Tremor, vibração, gráficos, teclas e licenças.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _path: String = "user://keys_test_%d.cfg" % OS.get_process_id()
var _kept: Dictionary[String, Variant] = {}


func before_each() -> void:
	GameSettings.value("shake")
	_kept = GameSettings._values.duplicate()
	KeyBinds.path = _path
	Party.clear()


func after_each() -> void:
	KeyBinds.reset()
	KeyBinds.path = KeyBinds.PATH
	GameSettings._values = _kept
	GameSettings.apply()
	Party.main_pad = Pilot.NO_DEVICE


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return event


func _shaken(share: float) -> float:
	GameSettings._values["shake"] = share
	var camera: IsoCamera = IsoCamera.new()
	add_child_autofree(camera)
	camera.add_trauma(1.0, Vector3.RIGHT)
	camera._update_shake(1.0 / 60.0)
	return absf(camera.h_offset) + absf(camera.v_offset)


func test_tremor_segue_a_opcao() -> void:
	var full: float = _shaken(1.0)
	assert_gt(full, 0.0)
	assert_almost_eq(_shaken(0.5), full * 0.5, 0.001)
	assert_eq(_shaken(0.0), 0.0)


func test_graficos_mudam_a_suavizacao() -> void:
	GameSettings._values["graphics"] = 0
	GameSettings.apply()
	assert_eq(get_tree().root.msaa_3d, Viewport.MSAA_DISABLED)
	GameSettings._values["graphics"] = 2
	GameSettings.apply()
	assert_eq(get_tree().root.msaa_3d, Viewport.MSAA_4X)
	GameSettings._values["graphics"] = 99
	GameSettings.apply()
	assert_eq(get_tree().root.msaa_3d, Viewport.MSAA_4X, "arquivo mexido à mão não derruba")


func test_so_vibra_o_controle_de_quem_joga() -> void:
	var agent: AgentCube = AGENT.instantiate()
	add_child_autofree(agent)
	Party.main_pad = 3
	assert_eq(Rumble.pad_of(agent), 3)
	agent.is_player = false
	assert_eq(Rumble.pad_of(agent), Pilot.NO_DEVICE, "aliado de IA não vibra")


func test_troca_de_tecla_vale_e_volta() -> void:
	KeyBinds.bind(&"gas", _key(KEY_G))
	assert_true(InputMap.action_has_event(&"gas", _key(KEY_G)))
	assert_false(InputMap.action_has_event(&"gas", _key(KEY_F)))
	KeyBinds._put(&"gas", KeyBinds._defaults(&"gas"))
	KeyBinds.apply()
	assert_true(InputMap.action_has_event(&"gas", _key(KEY_G)), "ficou guardada")
	KeyBinds.reset()
	assert_true(InputMap.action_has_event(&"gas", _key(KEY_F)))


func test_troca_nao_mexe_no_controle() -> void:
	var pads: Array[InputEvent] = InputMap.action_get_events(&"gas").filter(Party._is_pad)
	KeyBinds.bind(&"gas", _key(KEY_G))
	assert_eq(InputMap.action_get_events(&"gas").filter(Party._is_pad).size(), pads.size())


func test_nenhuma_acao_fica_sem_tecla() -> void:
	KeyBinds.bind(&"gas", _key(KEY_E))
	assert_true(InputMap.action_has_event(&"ability", _key(KEY_F)), "as duas trocam")
	KeyBinds.bind(&"attack", _key(KEY_SPACE))
	for action: StringName in KeyBinds.NAMES:
		assert_gt(KeyBinds.events(action).size(), 0, action)


func test_esc_e_numeros_nao_se_trocam() -> void:
	for code: Key in KeyBinds.TAKEN:
		assert_false(KeyBinds.is_bindable(_key(code)))


func test_licenca_do_godot_esta_no_jogo() -> void:
	var text: String = LegalText.full()
	assert_string_contains(text, "Permission is hereby granted, free of charge")
	assert_string_contains(text, "Kenney")
	assert_string_contains(text, "FreeType")
	assert_string_contains(text, "The Inter Project Authors")
	assert_string_contains(text.to_upper(), "SIL OPEN FONT LICENSE")


func test_teclas_pelo_menu() -> void:
	var menu: GameMenu = GameMenu.new()
	add_child_autofree(menu)
	menu.open()
	menu.go(menu._keys_page)
	var first: Button = menu._keys.get_child(0)
	first.pressed.emit()
	menu._input(_key(KEY_T))
	assert_eq(KeyBinds.text(&"move_up"), "T")
	menu._input(_key(KEY_ESCAPE))
	assert_eq(menu._page, menu.options_page, "Esc volta uma página")
	menu.close()
