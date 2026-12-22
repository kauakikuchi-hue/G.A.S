extends GutTest
## Esquiva, sequência de golpes, investida e ondas.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const CHARGER: PackedScene = preload("res://enemies/enemy_charger.tscn")
const LIGHT: AttackData = preload("res://data/attack_light.tres")

var _agent: AgentCube


func before_each() -> void:
	var ground: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(60, 0.2, 60)
	shape.shape = box
	shape.position.y = -0.1
	ground.add_child(shape)
	add_child_autofree(ground)
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)


func _damageable() -> Damageable:
	return _agent.get_node("Damageable") as Damageable


func _attack() -> AgentAttack:
	return _agent.get_node("Attack") as AgentAttack


func _dodge() -> AgentDodge:
	return _agent.get_node("Dodge") as AgentDodge


func test_esquiva_anda_nao_leva_dano_e_depois_volta_a_levar() -> void:
	await wait_physics_frames(3)
	var start: Vector3 = _agent.global_position
	_dodge().request()
	await wait_physics_frames(4)
	assert_true(_agent.is_dodging())
	_damageable().take_hit(LIGHT, Vector3.RIGHT, Vector3.ZERO)
	assert_eq(_damageable().health, 100.0)
	await wait_physics_frames(_dodge().data.frames + 2)
	assert_false(_agent.is_dodging())
	assert_gt(start.distance_to(_agent.global_position), 2.0)
	_damageable().take_hit(LIGHT, Vector3.RIGHT, Vector3.ZERO)
	assert_lt(_damageable().health, 100.0)


func test_esquiva_cancela_o_golpe_e_tem_espera() -> void:
	_attack().request()
	await wait_physics_frames(3)
	_dodge().request()
	await wait_physics_frames(2)
	assert_false(_attack().is_attacking())
	await wait_physics_frames(_dodge().data.frames)
	_dodge().request()
	await wait_physics_frames(3)
	assert_false(_agent.is_dodging(), "ainda na espera")


func test_terceiro_golpe_emendado_e_o_pesado() -> void:
	var seen: Array[bool] = []
	_attack().request()
	for i: int in 3:
		seen.append(_attack().attack.is_heavy())
		var before: int = _attack().get_combo_index()
		_attack().request()
		var moved: Callable = func() -> bool: return _attack().get_combo_index() != before
		await wait_until(moved, 1.0)
	assert_eq(seen, [false, false, true] as Array[bool])


func test_sequencia_recomeca_se_o_jogador_para() -> void:
	_attack().request()
	await wait_physics_frames(AttackTimeline.total_frames(LIGHT) + AgentAttack.CHAIN_FRAMES + 5)
	_attack().request()
	assert_eq(_attack().get_combo_index(), 0)


func test_investida_acerta_na_faixa_e_atravessa() -> void:
	var enemy: EnemyCube = CHARGER.instantiate()
	enemy.position = Vector3(0, 0, -5)
	add_child_autofree(enemy)
	await wait_until(enemy.is_attacking, 2.0)
	await wait_physics_frames(enemy.attack.startup_frames - 3)
	assert_eq(_damageable().health, 100.0, "nada antes do fim do aviso")
	await wait_physics_frames(enemy.attack.active_frames + 6)
	assert_eq(_damageable().health, 100.0 - enemy.attack.damage)
	assert_gt(enemy.global_position.z, 0.5, "passou pelo agente")


func test_cura_nao_passa_do_maximo_nem_levanta_quem_caiu() -> void:
	_damageable().take_hit(LIGHT, Vector3.RIGHT, Vector3.ZERO)
	_damageable().heal(35.0)
	assert_eq(_damageable().health, 100.0)
	var kill: AttackData = AttackData.new()
	kill.damage = 999.0
	_damageable().take_hit(kill, Vector3.RIGHT, Vector3.ZERO)
	_damageable().heal(35.0)
	assert_eq(_damageable().health, 0.0)


func test_ondas_crescem_e_a_ultima_se_repete() -> void:
	var data: WaveData = load("res://data/waves.tres")
	var last: int = 0
	for wave: int in range(1, data.grunts.size() + 1):
		var total: int = (
			WaveData.count_at(data.grunts, wave)
			+ WaveData.count_at(data.chargers, wave)
			+ WaveData.count_at(data.brutes, wave)
		)
		assert_gt(total, last, "onda %d" % wave)
		last = total
	assert_eq(WaveData.count_at(data.grunts, 99), data.grunts[-1])


func test_sala_manda_onda_longe_do_jogador_e_acaba_com_a_equipe() -> void:
	var room: Node = (load("res://levels/test_room.tscn") as PackedScene).instantiate()
	add_child_autofree(room)
	var director: WaveDirector = room.get_node("WaveDirector")
	var player: AgentCube = room.get_node("Player")
	await wait_physics_frames(director.data.pause_frames + 5)
	assert_eq(director.wave, 1)
	assert_eq(director.alive_count(), 4)
	for node: Node in room.get_children():
		if node is EnemyCube:
			var gap: float = (node as EnemyCube).global_position.distance_to(player.global_position)
			assert_gt(gap, 6.0)
	var kill: AttackData = AttackData.new()
	kill.damage = 999.0
	for agent: AgentCube in (room.get_node("Squad") as Squad).members:
		agent.damageable.take_hit(kill, Vector3.RIGHT, Vector3.ZERO)
	assert_eq(director.wave, 0)
	assert_eq(director.alive_count(), 0)
