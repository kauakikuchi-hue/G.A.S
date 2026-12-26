extends GutTest
## Reações que nascem do movimento (esquiva, rastro) e o que o corpo guarda de uma run para outra.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")

var _settings: GasSettings = load("res://data/gas.tres")
var _agent: AgentCube


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_agent = _ally(Vector3.ZERO)


func _ally(pos: Vector3) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.position = pos
	add_child_autofree(agent)
	return agent


## Mutante de pé e parado.
func _enemy(pos: Vector3, scene: PackedScene = GRUNT) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	enemy.set_physics_process(false)
	enemy._spawn_left = 0
	return enemy


func _use(power: String, ids: Array[StringName] = []) -> void:
	_agent.gas.state.power = load("res://data/power_%s.tres" % power)
	_agent.gas.state.reactions = []
	for id: StringName in ids:
		_agent.gas.state.add_reaction(GasReaction.by_id(id))
	assert_eq(_agent.gas.state.reactions.size(), ids.size(), "a reação serve ao poder")
	_agent.gas.request()
	await wait_physics_frames(_settings.inhale_frames + 3)


func test_encontrao_derruba_quem_esta_no_caminho() -> void:
	await _use("shell", [&"tackle"])
	var enemy: EnemyCube = _enemy(_agent.facing() * 2.0)
	var aside: EnemyCube = _enemy(_agent.facing().cross(Vector3.UP) * 5.0)
	(_agent.get_node("Dodge") as AgentDodge).request()
	await wait_physics_frames(18)
	assert_true(enemy.life.is_fallen())
	assert_false(aside.life.is_fallen())


func test_pavio_acende_o_rastro_inteiro() -> void:
	await _use("trail", [&"fuse"])
	for i: int in 5:
		_agent.global_position = Vector3(0, 0, -1.5 * (i + 1))
		await wait_physics_frames(2)
	var far: EnemyCube = _enemy(Vector3(1.8, 0, 0), BRUTE)
	var before: float = far.life.health
	GasPatch.light(get_tree(), Vector3(30, 0, 0), GasPatch.SPARK)
	await wait_physics_frames(3)
	assert_eq(far.life.health, before, "tiro longe não acende")
	Grenade.throw(_agent, Vector3(0, 0, -7.5), 1.0)
	await wait_physics_frames(Grenade.FUSE + 45)
	assert_almost_eq(far.life.health, before - 24.0, 0.1, "o fogo chegou na outra ponta, uma vez")


func test_escorregao_derruba_quem_corre() -> void:
	await _use("trail", [&"slip"])
	var runner: EnemyCube = _enemy(Vector3(0.6, 0, 0))
	var walker: EnemyCube = _enemy(Vector3(-0.6, 0, 0))
	runner.velocity = Vector3(5, 0, 0)
	walker.velocity = Vector3(1, 0, 0)
	await wait_physics_frames(2)
	assert_true(runner.life.is_fallen())
	assert_false(walker.life.is_fallen())


func test_ceifa_renova_a_esquiva_e_o_proximo_golpe_derruba() -> void:
	await _use("wraith", [&"reap"])
	var enemy: EnemyCube = _enemy(_agent.facing() * 2.0)
	var dodge: AgentDodge = _agent.get_node("Dodge")
	dodge.request()
	await wait_physics_frames(dodge.data.frames + 1)
	assert_true(_agent.is_dodging(), "a esquiva recomeçou no caminho")
	assert_false(enemy.life.is_fallen())
	_agent.shot.fired.emit(enemy.life)
	assert_true(enemy.life.is_fallen())


func test_atras_de_voce_termina_nas_costas() -> void:
	await _use("wraith", [&"behind_you"])
	var enemy: EnemyCube = _enemy(Vector3(2, 0, 0), BRUTE)
	var front: Vector3 = -(enemy.get_node("Body") as Node3D).global_basis.z.normalized()
	(_agent.get_node("Dodge") as AgentDodge).request()
	await wait_physics_frames(18)
	var to: Vector3 = _agent.global_position - enemy.global_position
	assert_lt(to.normalized().dot(front), -0.8, "atrás")
	assert_lt(to.length(), 2.5)
	assert_gt(_agent.facing().dot(front), 0.9, "olhando para as costas")


func test_reacao_salva_volta_e_some_com_recruta_novo() -> void:
	var state: GasState = _agent.gas.state
	state.power = load("res://data/power_pulse.tres")
	state.body = load("res://data/body_dense.tres")
	state.reactions = []
	state.add_reaction(GasReaction.by_id(&"echo"))
	state.add_reaction(GasReaction.by_id(&"echo"))
	state.add_reaction(GasReaction.by_id(&"chain"))
	state.add_reaction(GasReaction.by_id(&"burp"))
	assert_eq(state.reactions.size(), 2, "sem repetir e sem a de outro poder")
	var member: Dictionary = {"gas": state, "reload_time": 1.0, "skills": SkillSet.new()}
	var data: Dictionary = JSON.parse_string(JSON.stringify(RunSave._member_data(member)))
	var back: GasState = RunSave.gas_from(data, _settings)
	assert_true(back.has_reaction(&"echo") and back.has_reaction(&"burp"))
	assert_eq(back.reactions.size(), 2)
	data["reactions"] = ["../../x", 7, "chain"]
	assert_eq(RunSave.gas_from(data, _settings).reactions.size(), 0, "arquivo mexido")
	data.erase("reactions")
	assert_eq(RunSave.gas_from(data, _settings).reactions.size(), 0, "run antiga")
	state.start_mission()
	assert_eq(state.reactions.size(), 2, "passa de missão")
	_agent.new_recruit()
	assert_eq(_agent.gas.state.reactions.size(), 0)
