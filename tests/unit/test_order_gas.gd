extends GutTest
## "É uma ordem": o 1 aponta e o aliado inala, pagando ele mesmo.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _squad: Squad
var _player: AgentCube


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_player = AGENT.instantiate()
	_player.tag = "3F"
	add_child_autofree(_player)
	_squad = Squad.new()
	_squad.data = load("res://data/squad.tres")
	_squad.brain = load("res://data/brain.tres")
	add_child_autofree(_squad)
	_squad.assemble(_player)
	for agent: AgentCube in _squad.members:
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
		agent.global_position = Vector3(agent.number() * 3.0, 0, 0)
	_player.global_position = Vector3.ZERO
	await wait_physics_frames(2)


func after_each() -> void:
	for action: StringName in [&"mark", &"gas", &"order_gas"]:
		Input.action_release(action)
	Pilot.main().feed(null)
	Party.clear()
	Session.clear()


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _kill(agent: AgentCube) -> void:
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	hit.hitstop_frames = 0
	agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)


## O cursor em cima deste ponto do chão.
func _point(at: Vector3) -> void:
	var frame: PilotFrame = PilotFrame.new()
	frame.pointer = true
	frame.aim = at
	Pilot.main().feed(frame)


func _uses(number: int) -> int:
	return _member(number).gas.state.uses_left


func test_sem_mira_vale_o_mais_perto_que_pode() -> void:
	watch_signals(_member(1))
	assert_true(_squad.orders.order_gas())
	assert_eq(_uses(1), 2)
	assert_eq(_player.gas.state.uses_left, 3, "o jogador não inala")
	assert_lt(_member(1).damageable.max_health, 100.0, "quem paga é ele")
	assert_signal_emitted_with_parameters(_member(1), "gestured", [AgentGesture.ORDER])
	assert_true(_squad.orders.order_gas(), "o 1 já está inalando: vai o próximo")
	assert_eq(_uses(2), 2)
	await wait_physics_frames(20)
	assert_true(_member(1).gas.is_active() and _member(2).gas.is_active())


func test_a_mira_escolhe_e_quem_nao_pode_recusa() -> void:
	_point(_member(4).global_position + Vector3(0.5, 0, 0))
	assert_true(_squad.orders.order_gas())
	assert_eq(_uses(4), 2)
	assert_false(_squad.orders.order_gas(), "com o poder ativo não obedece")
	assert_eq([_uses(1), _uses(2), _uses(4), _uses(5)], [3, 3, 2, 3], "ninguém vai no lugar")
	_point(_member(5).global_position)
	_member(5).gas.state.uses_left = 0
	assert_false(_squad.orders.order_gas(), "sem uso")
	_kill(_member(2))
	_point(_member(2).global_position)
	assert_false(_squad.orders.order_gas(), "caído")
	assert_eq(_squad.orders._sfx.pitch_scale, 0.5, "som de recusa")


func test_sem_o_1_ninguem_obedece() -> void:
	_kill(_member(1))
	assert_false(_squad.orders.order_gas())
	assert_eq(_uses(2), 3)


func test_aliado_de_outra_pessoa_tambem_obedece() -> void:
	var guest: Pilot = Party.join(3)
	_squad.party.welcome(guest)
	var his: AgentCube = _squad.party.agent_of(guest)
	_point(his.global_position)
	assert_true(_squad.orders.order_gas())
	assert_eq(his.gas.state.uses_left, 2)


func test_tecla_e_marcar_mais_gas_sem_o_proprio_inalar_nem_marcar() -> void:
	Input.action_press(&"order_gas")
	await wait_physics_frames(2)
	Input.action_release(&"order_gas")
	assert_eq(_uses(1), 2)
	Input.action_press(&"mark")
	await wait_physics_frames(4)
	Input.action_press(&"gas")
	await wait_physics_frames(3)
	Input.action_release(&"gas")
	await wait_physics_frames(QuickMarks.HOLD_FRAMES + 4)
	Input.action_release(&"mark")
	await wait_physics_frames(3)
	assert_eq(_uses(2), 2, "o próximo aliado")
	assert_eq(_player.gas.state.uses_left, 3)
	assert_null(_squad.marks.mark_of(0), "nem ponto, nem perigo")
	Input.action_press(&"gas")
	await wait_physics_frames(2)
	assert_eq(_player.gas.state.uses_left, 2, "sozinho, o gás é dele")
