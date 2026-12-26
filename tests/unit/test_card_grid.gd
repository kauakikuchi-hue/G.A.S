extends GutTest
## Andar pelos cartões nas duas direções e a escolha que viaja como comando no online.

const COLUMNS: int = 3


func _go(at: int, turn: Vector2i, count: int, columns: int = COLUMNS) -> int:
	return CardGrid.step(at, turn, count, columns)


func test_para_os_lados_para_na_ponta_da_fileira() -> void:
	assert_eq(_go(0, Vector2i.RIGHT, 7), 1)
	assert_eq(_go(1, Vector2i.LEFT, 7), 0)
	assert_eq(_go(0, Vector2i.LEFT, 7), 0, "ponta esquerda")
	assert_eq(_go(2, Vector2i.RIGHT, 7), 2, "não pula para a fileira de baixo")
	assert_eq(_go(3, Vector2i.LEFT, 7), 3, "nem para a de cima")
	assert_eq(_go(6, Vector2i.RIGHT, 7), 6, "o último cartão, sozinho na fileira")


func test_para_cima_e_para_baixo_fica_na_mesma_coluna() -> void:
	assert_eq(_go(1, Vector2i.DOWN, 9), 4)
	assert_eq(_go(4, Vector2i.DOWN, 9), 7)
	assert_eq(_go(7, Vector2i.UP, 9), 4)


func test_na_ultima_fileira_incompleta_cai_no_ultimo_cartao() -> void:
	assert_eq(_go(3, Vector2i.DOWN, 7), 6)
	assert_eq(_go(4, Vector2i.DOWN, 7), 6, "embaixo não há cartão: vai ao mais perto")
	assert_eq(_go(5, Vector2i.DOWN, 7), 6)
	assert_eq(_go(6, Vector2i.UP, 7), 3)


func test_alem_das_pontas_sai_da_grade() -> void:
	assert_eq(_go(1, Vector2i.UP, 7), CardGrid.ABOVE)
	assert_eq(_go(6, Vector2i.DOWN, 7), CardGrid.BELOW)
	assert_eq(_go(7, Vector2i.DOWN, 9), CardGrid.BELOW)
	assert_eq(_go(0, Vector2i.DOWN, 2), CardGrid.BELOW, "uma fileira só")


func test_vale_para_qualquer_numero_de_colunas() -> void:
	assert_eq(_go(3, Vector2i.RIGHT, 12, 4), 3)
	assert_eq(_go(3, Vector2i.DOWN, 12, 4), 7)
	assert_eq(_go(0, Vector2i.DOWN, 3, 1), 1)


func test_todo_cartao_e_alcancavel_so_com_as_setas() -> void:
	for columns: int in [2, 3, 4]:
		for count: int in range(1, 13):
			var seen: Array[int] = [0]
			var next: int = 0
			while next < seen.size():
				for turn: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					var to: int = _go(seen[next], turn, count, columns)
					if to >= 0 and to not in seen:
						seen.append(to)
				next += 1
			assert_eq(seen.size(), count, "%d cartões em %d colunas" % [count, columns])


func test_a_escolha_vai_e_volta_nos_cinco_comandos() -> void:
	var seen: Array[int] = []
	for part: int in 2:
		for index: int in ShopCode.PER_PART:
			var code: int = ShopCode.pack(part, index)
			assert_does_not_have(seen, code)
			seen.append(code)
			assert_eq(ShopCode.unpack(code), Vector2i(part, index))
			assert_lt(code, ShopCode.EXIT)
	assert_eq(ShopCode.actions(ShopCode.EXIT).size(), ShopScreen.PICKS.size())


func test_o_comando_do_piloto_vira_a_escolha_uma_vez() -> void:
	var pilot: Pilot = Pilot.new()
	pilot.feed(PilotFrame.new())
	assert_eq(ShopCode.read(pilot), 0)
	var frame: PilotFrame = PilotFrame.new()
	for action: StringName in ShopCode.actions(ShopCode.pack(1, 6)):
		frame.bits |= 1 << Pilot.ACTIONS.find(action)
	pilot.feed(frame)
	assert_eq(ShopCode.unpack(ShopCode.read(pilot)), Vector2i(1, 6))
	pilot.feed(frame)
	assert_eq(ShopCode.read(pilot), 0, "o mesmo comando no quadro seguinte não repete")
