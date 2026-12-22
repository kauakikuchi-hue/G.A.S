extends GutTest
## Salvamento da run entre missões.

const TEST_PATH: String = "user://run_test.json"

var _settings: GasSettings = load("res://data/gas.tres")
var _real_path: String = RunSave.path


func before_each() -> void:
	RunSave.path = TEST_PATH
	Session.clear()


func after_each() -> void:
	if FileAccess.file_exists(TEST_PATH):
		DirAccess.remove_absolute(TEST_PATH)
	RunSave.path = _real_path
	Session.clear()


func _agent() -> AgentCube:
	var agent: AgentCube = (
		(load("res://agents/agent_cube.tscn") as PackedScene).instantiate() as AgentCube
	)
	agent.is_player = false
	add_child_autofree(agent)
	return agent


func test_run_volta_igual_depois_de_fechar_o_jogo() -> void:
	var before: AgentCube = _agent()
	before.become("4E")
	before.wallet.money = 77
	before.shot.set_reload_time(0.75)
	before.gas.state.use()
	before.gas.state.disease = before.gas.state.body.disease
	Session.store(before)
	Session.save()
	Session.clear()
	var after: AgentCube = _agent()
	Session.resume(_settings)
	Session.restore(after)
	assert_eq(after.tag, "4E")
	assert_eq(after.wallet.money, 77)
	assert_eq(after.shot.reload_time, 0.75)
	assert_eq(after.gas.state.power, before.gas.state.power)
	assert_eq(after.gas.state.disease, before.gas.state.disease)
	assert_true(after.gas.state.revealed)
	assert_almost_eq(after.damageable.max_health, 85.0, 0.01)
	assert_eq(after.gas.state.uses_left, _settings.uses_per_mission, "usos voltam entre missões")


func test_arquivo_estragado_vale_como_nenhum() -> void:
	for text: String in [
		"", "{", "[1]", '{"version": 1, "tag": "9Z"}', '{"version": 1, "tag": "1F"}'
	]:
		var file: FileAccess = FileAccess.open(TEST_PATH, FileAccess.WRITE)
		file.store_string(text)
		file.close()
		Session.resume(_settings)
		var agent: AgentCube = _agent()
		agent.wallet.money = 5
		Session.restore(agent)
		assert_eq(agent.wallet.money, 5, text)


func test_so_carrega_dados_do_jogo() -> void:
	var data: Dictionary = {"body": "user://x.tres", "power": "res://data/../agents/squad.gd"}
	assert_null(RunSave.gas_from(data, _settings))
