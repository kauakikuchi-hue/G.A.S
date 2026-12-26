extends GutTest
## O mundo lento do Quickstep: os mutantes andam um quadro a cada tantos, e o relógio é um só.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const ROOM: PackedScene = preload("res://levels/test_room.tscn")


func after_each() -> void:
	SlowTime.stop()
	PathGrid.current = null


func test_um_quadro_a_cada_tantos_e_depois_volta() -> void:
	assert_false(SlowTime.skips())
	assert_eq(SlowTime.rate(), 1.0)
	SlowTime.begin(30)
	var lived: int = 0
	for i: int in 30:
		if not SlowTime.is_on():
			break
		lived += int(not SlowTime.skips())
		await get_tree().physics_frame
	assert_between(lived, 5, 7)
	await wait_physics_frames(3)
	assert_false(SlowTime.is_on())
	assert_eq(SlowTime.agent_pace(), 1.0)
	assert_eq(Engine.time_scale, 1.0, "o relógio do jogo não muda, por causa do online")


func test_o_mutante_anda_bem_menos_e_volta_ao_normal() -> void:
	var room: Node = ROOM.instantiate()
	add_child_autofree(room)
	(room.get_node("WaveDirector") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var squad: Squad = room.get_node("Squad")
	for agent: AgentCube in squad.members:
		(agent.get_node("Brain") as AgentBrain).set_physics_process(false)
		agent.damageable.damage_multiplier = 0.0
	var enemy: EnemyCube = (load("res://enemies/enemy_stalker.tscn") as PackedScene).instantiate()
	room.add_child(enemy)
	enemy.global_position = squad.player.global_position + Vector3(9.0, 0.0, 0.0)
	await wait_physics_frames(40)
	var at: Vector3 = enemy.global_position
	await wait_physics_frames(25)
	var free: float = enemy.global_position.distance_to(at)
	SlowTime.begin(25)
	at = enemy.global_position
	await wait_physics_frames(25)
	var slow: float = enemy.global_position.distance_to(at)
	assert_gt(free, 0.5)
	assert_lt(slow, free * 0.4)
