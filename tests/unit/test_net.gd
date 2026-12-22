extends GutTest
## O que o online faz sem rede: código da sala, comando em bytes e a conta dos quadros.


func test_codigo_da_sala_vai_e_volta() -> void:
	for ip: String in ["192.168.0.10", "10.1.2.3", "200.255.1.254"]:
		var place: Dictionary = RoomCode.decode(RoomCode.encode(ip, 24680))
		assert_eq(place, {"ip": ip, "port": 24680})
	var code: String = RoomCode.encode("192.168.0.10", 24680)
	assert_eq(RoomCode.decode(code.to_lower().replace("-", " "))["port"], 24680)


func test_codigo_ruim_e_recusado() -> void:
	for bad: String in ["", "ABC", "UUUUU-UUUUU", "00000-00000", "!!!!!-!!!!!"]:
		assert_true(RoomCode.decode(bad).is_empty(), bad)
	assert_eq(RoomCode.encode("", 24680), "")
	assert_eq(RoomCode.encode("300.1.1.1", 24680), "")


func test_comando_cabe_em_dez_bytes() -> void:
	var frame: PilotFrame = PilotFrame.new()
	frame.bits = 0b1010001
	frame.move = Vector2(0.6, -0.8)
	frame.aim = Vector3(-41.37, 0.0, 88.02)
	frame.pointer = true
	var data: PackedByteArray = frame.pack()
	assert_eq(data.size(), PilotFrame.SIZE)
	var back: PilotFrame = PilotFrame.unpack(data)
	assert_eq(back.bits, frame.bits)
	assert_true(back.pointer)
	assert_almost_eq(back.move, frame.move, Vector2.ONE * 0.01)
	assert_almost_eq(back.aim, frame.aim, Vector3.ONE * 0.011)
	assert_eq(PilotFrame.unpack(PackedByteArray([1, 2])).bits, 0, "pacote cortado")


func test_toda_acao_cabe_no_comando() -> void:
	assert_lt(Pilot.ACTIONS.size(), PilotFrame.POINTER_BIT)
	for action: StringName in Pilot.ACTIONS:
		assert_true(InputMap.has_action(action), action)


func _data(bits: int) -> PackedByteArray:
	var frame: PilotFrame = PilotFrame.new()
	frame.bits = bits
	return frame.pack()


func _pair() -> Array[Lockstep]:
	var host: Lockstep = Lockstep.new()
	host.setup(true, [0, 1], 3)
	var guest: Lockstep = Lockstep.new()
	guest.setup(false, [0, 1], 3)
	return [host, guest]


func test_o_quadro_espera_o_comando_de_todos() -> void:
	var pair: Array[Lockstep] = _pair()
	assert_true(pair[0].has(2), "os primeiros quadros já vêm prontos")
	assert_false(pair[0].has(3))
	pair[0].add_input(0, 3, _data(5))
	assert_false(pair[0].has(3), "falta o convidado")
	pair[0].add_input(1, 3, _data(9))
	assert_true(pair[0].has(3))
	pair[1].add_bundle(3, pair[0].bundle(3))
	assert_eq(pair[1].frame_of(3, 0).bits, 5)
	assert_eq(pair[1].frame_of(3, 1).bits, 9)


func test_pacote_repetido_ou_fora_de_ordem_nao_estraga() -> void:
	var pair: Array[Lockstep] = _pair()
	pair[0].add_input(1, 4, _data(1))
	assert_eq(pair[0].next_input[1], 3, "falta o 3")
	pair[0].add_input(1, 3, _data(2))
	pair[0].add_input(1, 3, _data(7))
	pair[0].add_input(0, 3, _data(0))
	assert_eq(pair[0].frame_of(3, 1).bits, 2)
	pair[0].add_input(9, 3, _data(1))
	pair[0].add_input(1, 4, PackedByteArray([1]))
	assert_eq(pair[0].next_input[1], 4)


func test_quem_sai_sai_no_mesmo_quadro_para_todos() -> void:
	var pair: Array[Lockstep] = _pair()
	pair[0].add_input(0, 3, _data(5))
	pair[0].drop(1)
	assert_true(pair[0].has(3), "não espera mais por ele")
	assert_eq(pair[0].leaving(3), [1] as Array[int])
	pair[0].add_input(0, 4, _data(5))
	assert_eq(pair[0].leaving(4), [] as Array[int])


func test_a_run_viaja_inteira() -> void:
	Session.clear()
	var agent: AgentCube = (load("res://agents/agent_cube.tscn") as PackedScene).instantiate()
	agent.tag = "3D"
	add_child_autofree(agent)
	agent.wallet.money = 77
	agent.skills.learned.points = 2
	Session.store(agent)
	var data: Dictionary = bytes_to_var(var_to_bytes(Session.export_run()))
	Session.clear()
	Session.import_run(data)
	assert_eq(Session.export_run(), data)
	Session.import_run({"version": 1, "tag": "9Z"})
	Session.clear()
