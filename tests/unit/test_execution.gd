extends GutTest
## Mutante finaliza agente caído: a carência, um por vez, a interrupção e a perda.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const LIGHT: AttackData = preload("res://data/attack_light.tres")
const HEAVY: AttackData = preload("res://data/attack_heavy.tres")
const SQUAD: SquadData = preload("res://data/squad.tres")
const BRAIN: BrainData = preload("res://data/brain.tres")

var _squad: Squad
var _fallen: AgentCube


func before_each() -> void:
	seed(3)
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child_autofree(body)
	var player: AgentCube = AGENT.instantiate()
	player.is_player = false
	player.tag = "1F"
	add_child_autofree(player)
	_squad = Squad.new()
	_squad.data = SQUAD.duplicate() as SquadData
	_squad.brain = BRAIN
	add_child_autofree(_squad)
	_squad.assemble(player)
	# Só o caído interessa: os outros ficam longe e quietos.
	for agent: AgentCube in _squad.members:
		agent.global_position = Vector3(30 + agent.number() * 2, 0, 0)
		(agent.get_node("Brain") as Node).set_physics_process(false)
	_fallen = _member(3)
	_fallen.global_position = Vector3.ZERO


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _knock_out() -> void:
	var hit: AttackData = AttackData.new()
	hit.damage = 9999.0
	hit.hitstop_frames = 0
	_fallen.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)


func _enemy(scene: PackedScene, at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	enemy.place_asleep(0.0)
	enemy.wake()
	enemy.stats = enemy.stats.duplicate() as EnemyStats
	enemy.stats.sight = 0.1
	return enemy


## Pula a carência.
func _wait_over() -> void:
	_squad.clock_of(_fallen).age = Execution.DATA.grace_frames


func test_espera_a_carencia_e_so_um_vai() -> void:
	var near: EnemyCube = _enemy(CHASER, Vector3(3, 0, 0))
	var far: EnemyCube = _enemy(CHASER, Vector3(-5, 0, 0))
	_knock_out()
	await wait_physics_frames(60)
	assert_null(_fallen.executioner)
	assert_eq(_squad.clock_of(_fallen).age, 60)
	_wait_over()
	await wait_physics_frames(15)
	assert_eq(_fallen.executioner, near)
	assert_null(far.execution.victim())


func test_finalizado_esta_perdido() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(1.2, 0, 0))
	watch_signals(_fallen)
	_knock_out()
	_wait_over()
	await wait_until(enemy.execution.is_striking, 1.0)
	await wait_physics_frames(Execution.DATA.frames - 5)
	assert_false(_squad.is_lost(_fallen))
	await wait_physics_frames(10)
	assert_true(_squad.is_lost(_fallen))
	assert_signal_emit_count(_fallen, "finished_off", 1)
	assert_null(_fallen.executioner)
	assert_eq(_squad.casualties(), 1)


func test_golpe_de_jogador_interrompe_e_o_leve_de_aliado_nao() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(1.2, 0, 0))
	enemy.life.revive(1000.0)
	_knock_out()
	_wait_over()
	await wait_until(enemy.execution.is_striking, 1.0)
	var ally: AgentCube = _member(4)
	assert_false(ally.driven)
	enemy.life.take_hit(LIGHT, Vector3.ZERO, Vector3.ZERO, 1.0, ally)
	assert_true(enemy.execution.is_striking())
	enemy.life.take_hit(HEAVY, Vector3.ZERO, Vector3.ZERO, 1.0, ally)
	assert_false(enemy.execution.is_striking(), "o pesado de qualquer um interrompe")
	assert_null(_fallen.executioner)
	await wait_physics_frames(120)
	assert_null(_fallen.executioner, "espera antes de tentar de novo")
	await wait_physics_frames(Execution.DATA.rest_frames - 80)
	await wait_until(enemy.execution.is_striking, 1.0)
	assert_true(enemy.execution.is_striking())
	enemy.life.take_hit(LIGHT, Vector3.ZERO, Vector3.ZERO, 1.0, _squad.player)
	assert_false(enemy.execution.is_striking())


func test_derrubar_o_mutante_interrompe() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(1.2, 0, 0))
	_knock_out()
	_wait_over()
	await wait_until(enemy.execution.is_striking, 1.0)
	enemy.life.health = 1.0
	enemy.life.take_hit(LIGHT, Vector3.ZERO, Vector3.ZERO, 1.0, _member(4))
	assert_true(enemy.life.is_fallen())
	assert_null(_fallen.executioner)


func test_levantado_no_meio_ele_desiste() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(1.2, 0, 0))
	_knock_out()
	_wait_over()
	await wait_until(enemy.execution.is_striking, 1.0)
	_member(5).global_position = Vector3(-1, 0, 0)
	_squad.clock_of(_fallen)._progress = _squad.data.revive_frames - 2.0
	await wait_physics_frames(6)
	assert_false(_fallen.is_down())
	assert_null(enemy.execution.victim())


func test_quem_luta_de_longe_nao_finaliza() -> void:
	var shooter: EnemyCube = _enemy(SHOOTER, Vector3(2, 0, 0))
	_knock_out()
	_wait_over()
	await wait_physics_frames(40)
	assert_null(shooter.execution.victim())


func test_aliado_mira_primeiro_quem_finaliza() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(1.2, 0, 0))
	var closer: EnemyCube = _enemy(CHASER, Vector3(8, 0, 6))
	var ally: AgentCube = _member(4)
	ally.global_position = Vector3(8, 0, 0)
	_knock_out()
	_wait_over()
	await wait_until(enemy.execution.is_striking, 1.0)
	var mind: AgentBrain = ally.get_node("Brain")
	mind._target = closer.life
	assert_eq(mind._choose_target(), enemy.life)
