extends GutTest
## O botão de usar um objeto do cenário: quem acende, quem pode e o que o aperto faz.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _settings: InteractSettings = Interactor.SETTINGS
var _agent: AgentCube
var _uses: Array[AgentCube] = []


func before_each() -> void:
	_uses = []
	_agent = _body(Pilot.main())


func after_each() -> void:
	Input.action_release(Interactor.ACTION)
	Party.clear()


func _body(pilot: Pilot, at: Vector3 = Vector3.ZERO) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.pilot = pilot
	agent.position = at
	add_child_autofree(agent)
	return agent


func _spot(at: Vector3, title: String = "PORTA") -> InteractSpot:
	var spot: InteractSpot = InteractSpot.new()
	spot.title = title
	spot.position = at
	var box: MeshInstance3D = MeshInstance3D.new()
	box.mesh = BoxMesh.new()
	spot.objects = [box] as Array[Node3D]
	add_child_autofree(box)
	add_child_autofree(spot)
	spot.used.connect(func(agent: AgentCube) -> void: _uses.append(agent))
	return spot


func _watch(agent: AgentCube) -> Interactor:
	var hand: Interactor = Interactor.watch(self, agent)
	autofree(hand)
	return hand


func _pick(at: Vector3, spots: Array[InteractSpot], held: InteractSpot = null) -> InteractSpot:
	return Interactor.pick(at, spots, held, _settings)


func test_vale_so_o_mais_perto() -> void:
	var near: InteractSpot = _spot(Vector3(0.5, 0, 0))
	var far: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var spots: Array[InteractSpot] = [far, near]
	assert_eq(_pick(Vector3.ZERO, spots), near)
	assert_eq(_pick(Vector3(1.2, 0, 0), spots), far)


func test_fora_do_alcance_nada_acende() -> void:
	var spots: Array[InteractSpot] = [_spot(Vector3.ZERO)]
	assert_null(_pick(Vector3(_settings.reach + 0.05, 0, 0), spots))
	assert_not_null(_pick(Vector3(_settings.reach - 0.05, 0, 0), spots))
	spots[0].reach = 4.0
	assert_not_null(_pick(Vector3(3.9, 0, 0), spots), "alcance próprio do objeto")


func test_a_altura_do_ponto_nao_conta() -> void:
	var spots: Array[InteractSpot] = [_spot(Vector3(0, 3, 0))]
	assert_not_null(_pick(Vector3.ZERO, spots))


func test_quem_ja_esta_aceso_tem_folga() -> void:
	var a: InteractSpot = _spot(Vector3.ZERO)
	var edge: Vector3 = Vector3(_settings.reach + _settings.slack * 0.5, 0, 0)
	assert_null(_pick(edge, [a] as Array[InteractSpot]), "para acender, precisa chegar")
	assert_eq(_pick(edge, [a] as Array[InteractSpot], a), a, "aceso, não pisca na beirada")
	var b: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var middle: Vector3 = Vector3(0.5 + _settings.slack * 0.25, 0, 0)
	assert_eq(_pick(middle, [a, b] as Array[InteractSpot], a), a, "nem troca no meio dos dois")


func test_a_tecla_usa_uma_vez_e_so_perto() -> void:
	var spot: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var hand: Interactor = _watch(_agent)
	await wait_physics_frames(2)
	assert_eq(hand.spot, spot)
	Input.action_press(Interactor.ACTION)
	await wait_physics_frames(6)
	assert_eq(_uses, [_agent] as Array[AgentCube], "segurar não repete")
	Input.action_release(Interactor.ACTION)
	_agent.global_position = Vector3(9, 0, 0)
	await wait_physics_frames(2)
	assert_null(hand.spot)
	Input.action_press(Interactor.ACTION)
	await wait_physics_frames(3)
	assert_eq(_uses.size(), 1, "longe, a tecla não faz nada")


func test_clicar_no_aviso_vale_como_a_tecla() -> void:
	_spot(Vector3(1.0, 0, 0))
	var hand: Interactor = _watch(_agent)
	await wait_physics_frames(2)
	hand.tap()
	await wait_physics_frames(3)
	assert_eq(_uses.size(), 1)


func test_o_mouse_e_o_dedo_de_verdade_no_botao_usam() -> void:
	_spot(Vector3(1.0, 0, 0))
	var hand: Interactor = _watch(_agent)
	# Acima da janela do GUT, que cobre a tela inteira.
	hand.prompt.layer = 200
	await wait_physics_frames(2)
	await wait_process_frames(2)
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	var touch: InputEventScreenTouch = InputEventScreenTouch.new()
	var used: int = 0
	for event: InputEvent in [click, touch] as Array[InputEvent]:
		event.set("position", hand.prompt.rect().get_center())
		for down: bool in [true, false]:
			event.set("pressed", down)
			get_viewport().push_input(event, true)
		await wait_physics_frames(3)
		used += 1
		assert_eq(_uses.size(), used, event.get_class())
	KeyBinds.on_touch = false


func test_convidado_so_usa_o_que_e_de_todos() -> void:
	var spot: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var guest: AgentCube = _body(Party.join_remote(1), Vector3(1.0, 0, 1.2))
	var hand: Interactor = _watch(guest)
	await wait_physics_frames(2)
	assert_null(hand.spot, "de fábrica, só o dono da sala")
	hand.tap()
	await wait_physics_frames(2)
	assert_eq(_uses.size(), 0)
	spot.for_guests = true
	await wait_physics_frames(2)
	hand.tap()
	await wait_physics_frames(2)
	assert_eq(_uses, [guest] as Array[AgentCube], "o sinal diz quem usou")


func test_o_objeto_acende_perto_e_apaga_longe() -> void:
	var spot: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var mesh: MeshInstance3D = spot.objects[0] as MeshInstance3D
	_watch(_agent)
	await wait_physics_frames(2)
	assert_true(spot.is_lit())
	assert_not_null(mesh.material_overlay)
	_agent.global_position = Vector3(9, 0, 0)
	await wait_physics_frames(2)
	assert_false(spot.is_lit())
	assert_null(mesh.material_overlay)


func test_desligado_ou_com_o_agente_parado_nao_acende() -> void:
	var spot: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var hand: Interactor = _watch(_agent)
	spot.enabled = false
	await wait_physics_frames(2)
	assert_null(hand.spot)
	spot.enabled = true
	_agent.process_mode = Node.PROCESS_MODE_DISABLED
	await wait_physics_frames(2)
	assert_null(hand.spot, "na abertura do jogo o agente ainda não anda")


func test_usar_apaga_o_objeto_antes_de_abrir_a_tela() -> void:
	var spot: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var lit: Array[bool] = []
	spot.used.connect(func(_who: AgentCube) -> void: lit.append(spot.is_lit()))
	var hand: Interactor = _watch(_agent)
	await wait_physics_frames(2)
	hand.tap()
	await wait_physics_frames(2)
	assert_eq(lit, [false] as Array[bool])


func test_o_aviso_diz_a_tecla_e_o_nome() -> void:
	var spot: InteractSpot = _spot(Vector3(1.0, 0, 0), "VESTIÁRIO")
	spot.note = "1 ponto"
	var hand: Interactor = _watch(_agent)
	await wait_physics_frames(2)
	await wait_process_frames(2)
	var prompt: InteractPrompt = hand.prompt
	assert_true(prompt.is_showing())
	assert_eq(prompt.text(), "%s VESTIÁRIO 1 ponto" % KeyBinds.short(Interactor.ACTION))
	assert_true(prompt.is_in_group(ShopScreen.HUD), "some com o resto quando uma tela abre")
	_agent.global_position = Vector3(9, 0, 0)
	await wait_physics_frames(2)
	await wait_process_frames(2)
	assert_false(prompt.is_showing())


func test_quem_sai_da_partida_leva_o_aviso() -> void:
	var spot: InteractSpot = _spot(Vector3(1.0, 0, 0))
	var hand: Interactor = _watch(_agent)
	await wait_physics_frames(2)
	assert_true(spot.is_lit())
	_agent.free()
	await wait_physics_frames(3)
	assert_false(is_instance_valid(hand))
	assert_false(spot.is_lit())
