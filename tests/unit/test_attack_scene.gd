extends GutTest
## Golpe de verdade numa cena: agente bate no boneco à frente.

var _agent: AgentCube
var _dummy: TrainingDummy


func before_each() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(20, 0.2, 20)
	shape.shape = box
	shape.position.y = -0.1
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_agent = (load("res://agents/agent_cube.tscn") as PackedScene).instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)
	_dummy = (load("res://enemies/training_dummy.tscn") as PackedScene).instantiate()
	add_child_autofree(_dummy)
	_dummy.global_position = _agent.global_position + Vector3(0, 0, -1.2)


func _attack() -> AgentAttack:
	return _agent.get_node("Attack") as AgentAttack


func test_golpe_acerta_uma_vez_so() -> void:
	_attack().request()
	await wait_physics_frames(30)
	assert_eq(_dummy.hits_taken, 1)


func test_nada_acerta_antes_do_ativo() -> void:
	var d: AttackData = _attack().attack
	_attack().request()
	await wait_physics_frames(d.startup_frames - 1)
	assert_eq(_dummy.hits_taken, 0)


func test_acerto_congela_os_dois_e_empurra_o_boneco() -> void:
	var start_z: float = _dummy.global_position.z
	# Conferido no instante do acerto: com o computador ocupado, a espera volta tarde demais.
	var frozen: Array[bool] = []
	var note: Callable = func() -> void:
		frozen.append(_agent.hitstop.is_frozen())
		frozen.append(_dummy.hitstop.is_frozen())
	_dummy.get_node("Damageable").connect("damaged", note.unbind(3), CONNECT_DEFERRED)
	_attack().request()
	await wait_physics_frames(30)
	assert_eq(frozen, [true, true] as Array[bool], "quem bate e quem apanha congelam")
	assert_lt(_dummy.global_position.z, start_z - 0.1, "boneco foi empurrado para longe")


func test_sem_mira_automatica_golpe_nas_costas_erra() -> void:
	(_agent.get_node("Aim") as AgentAim).uses_pointer = true
	_dummy.global_position = _agent.global_position + Vector3(0, 0, 1.2)
	_attack().request()
	await wait_physics_frames(30)
	assert_eq(_dummy.hits_taken, 0)


func test_pedido_durante_o_golpe_emenda_no_cancelamento() -> void:
	var d: AttackData = _attack().attack
	_attack().request()
	await wait_physics_frames(2)
	_attack().request()
	await wait_physics_frames(AttackTimeline.total_frames(d) + 2)
	assert_true(_attack().is_attacking(), "segundo golpe começou")
