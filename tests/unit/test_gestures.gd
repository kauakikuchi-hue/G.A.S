extends GutTest
## O gesto do 5, do 3 e do 1: aparece quando a mecânica é usada e nunca atrapalha a luta.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _agent: AgentCube
var _model: AgentModel


func before_each() -> void:
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)
	_model = (_agent.get_node("Model") as AgentLook).model()


## Altura da mão esquerda acima do ombro.
func _hand_height() -> float:
	var bones: Skeleton3D = _model._skeleton
	var hand: Vector3 = bones.get_bone_global_pose(bones.find_bone(AgentGesture.HAND)).origin
	var arm: Vector3 = bones.get_bone_global_pose(bones.find_bone(AgentGesture.UPPER)).origin
	return hand.y - arm.y


func test_a_mao_do_radio_sobe_e_depois_volta() -> void:
	await wait_physics_frames(3)
	var rest: float = _hand_height()
	_agent.gestured.emit(AgentGesture.CALL)
	await wait_physics_frames(25)
	assert_gt(_hand_height(), rest + 0.1)
	await wait_physics_frames(AgentGesture.FRAMES[AgentGesture.CALL])
	assert_eq(_model.gesture(), &"")
	assert_almost_eq(_hand_height(), rest, 0.05)


func test_golpe_encerra_o_gesto() -> void:
	await wait_physics_frames(3)
	_agent.gestured.emit(AgentGesture.ORDER)
	await wait_physics_frames(12)
	assert_eq(_model.gesture(), AgentGesture.ORDER)
	(_agent.get_node("Attack") as AgentAttack).request()
	await wait_physics_frames(int(AgentGesture.FALL) + 3)
	assert_eq(_model.gesture(), &"")


func test_curar_e_trocar_a_formacao_fazem_o_gesto() -> void:
	Session.clear()
	var room: Node = (load("res://levels/bunker/bunker.tscn") as PackedScene).instantiate()
	(room.get_node("Player") as AgentCube).is_player = false
	add_child_autofree(room)
	var squad: Squad = room.get_node("Squad")
	for number: int in [Squad.LEADER, Squad.MEDIC]:
		var who: AgentCube = null
		for agent: AgentCube in squad.members:
			if agent.number() == number:
				who = agent
		who.damageable.health = 20.0
		watch_signals(who)
		(who.get_node("Ability") as AgentAbility).request()
		assert_signal_emit_count(who, "gestured", 1, str(number))
	PathGrid.current = null
	Session.clear()
