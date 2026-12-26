extends GutTest
## Os três papéis do elevador: sorteio, risco, testemunha, tonel e pagamento.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")
const LOBBY: PackedScene = preload("res://levels/lobby/lobby.tscn")
const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const HEAVY: AttackData = preload("res://data/attack_enemy_crush.tres")
const LIGHT: AttackData = preload("res://data/attack_enemy_shot.tres")
const ORDER: Array[StringName] = [&"hunt", &"witness", &"barrel"]

var _director: BunkerDirector
var _squad: Squad


func before_each() -> void:
	Session.clear()


func after_each() -> void:
	Session.clear()
	Party.clear()
	PathGrid.current = null
	get_tree().paused = false


func _dice(number: int) -> RandomNumberGenerator:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = number
	return dice


func _sign(job: StringName, risk: String = "routine") -> void:
	var risks: Array[String] = [risk]
	for other: ContractRisk in ContractBoard.RISKS:
		if other.id != StringName(risk) and risks.size() < 3:
			risks.append(other.id)
	# O risco pedido fica no papel assinado.
	var at: int = ORDER.find(job)
	risks[0] = risks[at]
	risks[at] = risk
	ContractBoard.read({"risks": risks, "signed": String(job)})


func test_tres_papeis_com_riscos_diferentes() -> void:
	for number: int in 40:
		ContractBoard.clear()
		assert_true(ContractBoard.deal(_dice(number)))
		var risks: Array = ContractBoard.pack()["risks"]
		assert_eq(risks.size(), 3)
		assert_ne(risks[0], risks[1])
		assert_ne(risks[1], risks[2])
		assert_ne(risks[0], risks[2])


func test_mesma_semente_da_os_mesmos_papeis_e_nao_sorteia_de_novo() -> void:
	ContractBoard.deal(_dice(9))
	var first: Dictionary = ContractBoard.pack()
	assert_false(ContractBoard.deal(_dice(10)), "os papéis já estão na mesa")
	assert_eq(ContractBoard.pack(), first)
	ContractBoard.clear()
	ContractBoard.deal(_dice(9))
	assert_eq(ContractBoard.pack(), first, "online, todas as máquinas têm os mesmos")


func test_valores_da_mesa() -> void:
	ContractBoard.read({"risks": ["crowd", "dark", "clinic"]})
	assert_eq(ContractBoard.gain_text(0), "$ 45")
	assert_eq(ContractBoard.gain_text(1), "$ 78 + 1 treino")
	assert_eq(ContractBoard.gain_text(2), "$ 56 + 1 gás")
	ContractBoard.read({"risks": ["routine", "crowd", "dark"]})
	assert_eq(ContractBoard.gain_text(0), "$ 30")
	assert_eq(ContractBoard.gain_text(1), "$ 90 + 1 treino")
	assert_eq(ContractBoard.gain_text(2), "$ 52 + 1 gás")


func test_vai_e_volta_do_arquivo() -> void:
	ContractBoard.deal(_dice(3))
	ContractBoard.accept(1)
	ContractBoard.done = true
	var saved: Dictionary = ContractBoard.pack()
	var raw: Variant = JSON.parse_string(JSON.stringify(saved))
	ContractBoard.clear()
	ContractBoard.read(raw)
	assert_eq(ContractBoard.pack(), saved)


func test_lixo_e_run_antiga_voltam_ao_quadro_vazio() -> void:
	for raw: Variant in [
		null,
		12.0,
		"x",
		[],
		{},
		{"risks": 3.0},
		{"risks": ["crowd", "crowd", "dark"]},
		{"risks": [1.0, 2.0, 3.0]},
		{"risks": ["crowd", "dark"]},
	]:
		ContractBoard.read(raw)
		assert_eq(ContractBoard.papers().size(), 0)
		assert_false(ContractBoard.is_signed())
		assert_eq(ContractBoard.risk().id, &"routine")
	ContractBoard.read({"risks": ["crowd", "dark", "clinic"], "signed": 2.0, "done": 1.0})
	assert_false(ContractBoard.is_signed(), "papel que não existe não vale")
	assert_false(ContractBoard.done)


func test_dinheiro_so_com_a_missao_vencida_e_o_servico_feito() -> void:
	_sign(&"witness", "crowd")
	assert_eq(ContractBoard.pay(true), 0, "não entregou")
	ContractBoard.done = true
	assert_eq(ContractBoard.pay(false), 0, "perdeu a missão")
	assert_eq(ContractBoard.training(false), 0)
	assert_eq(ContractBoard.pay(true), 90)
	assert_eq(ContractBoard.training(true), 1)
	_sign(&"hunt", "crowd")
	assert_eq(ContractBoard.pay(true), 45, "a caçada é o vilão")


func test_fim_da_missao_paga_e_troca_os_papeis() -> void:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	add_child_autofree(agent)
	agent.become("1F")
	var reward: int = GradeTable.load_table().of_tag("1F").reward
	_sign(&"barrel", "clinic")
	ContractBoard.done = true
	Session.finish_mission(agent, true, 0)
	assert_eq(agent.wallet.money, reward + 56)
	assert_eq(ContractBoard.papers().size(), 0, "a próxima missão tem outros")


func test_elevador_da_base_abre_os_papeis_e_fechar_nao_leva_ninguem() -> void:
	var lobby: Lobby = LOBBY.instantiate()
	add_child_autofree(lobby)
	lobby._start_mission()
	var table: PaperScreen = lobby.get_node("PaperScreen")
	assert_eq(table.papers.size(), 3)
	assert_true(table.can_close)
	for i: int in 3:
		assert_eq(table.papers[i].image, ORDER[i])
	var before: Dictionary = ContractBoard.pack()
	table._age = PaperScreen.WARM_FRAMES + 1
	table.press(PaperScreen.NONE)
	await wait_physics_frames(PaperScreen.LEAVE_FRAMES + 3)
	assert_false(ContractBoard.is_signed())
	assert_eq(ContractBoard.pack(), before, "os três continuam os mesmos")
	lobby._start_mission()
	table = lobby.get_node("PaperScreen")
	table._age = PaperScreen.WARM_FRAMES + 1
	table.press(1)
	await wait_physics_frames(PaperScreen.STAMP_FRAMES + 3)
	assert_eq(ContractBoard.job().id, &"witness")
