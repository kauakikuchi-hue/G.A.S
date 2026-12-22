extends GutTest
## O efeito de cada caminho de habilidade no combate.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")
const PISTOL: AttackData = preload("res://data/attack_pistol.tres")

var _tree: SkillTree = SkillTree.load_tree()
var _squad: Squad
var _player: AgentCube


func before_each() -> void:
	Session.clear()


func after_each() -> void:
	Session.clear()


func _field(number: int) -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(80, 1, 80)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_player = AGENT.instantiate()
	_player.is_player = false
	_player.tag = "%dF" % number
	add_child_autofree(_player)
	_squad = Squad.new()
	_squad.data = load("res://data/squad.tres")
	_squad.brain = load("res://data/brain.tres")
	add_child_autofree(_squad)
	_squad.assemble(_player)


## Só o agente do teste age.
func _freeze_allies() -> void:
	for agent: AgentCube in _squad.members:
		agent.get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _teach(agent: AgentCube, id: StringName, levels: int = 1) -> float:
	agent.skills.learned.points = levels
	for i: int in levels:
		assert_true(agent.skills.learned.learn(_tree.find(id)))
	return agent.skills.value(id)


func _enemy(pos: Vector3, life: float = 1000.0) -> EnemyCube:
	var enemy: EnemyCube = GRUNT.instantiate()
	enemy.position = pos
	add_child_autofree(enemy)
	var dmg: Damageable = enemy.get_node("Damageable")
	dmg.revive(life)
	return enemy


func _life(enemy: EnemyCube) -> float:
	return (enemy.get_node("Damageable") as Damageable).health


func _shoot(agent: AgentCube, dir: Vector3) -> void:
	(agent.get_node("Aim") as AgentAim).forced_direction = dir
	agent.shot.begin_aim()
	agent.shot.release()
	await wait_for_signal(agent.shot.fired, 3.0)


func test_aliado_entra_na_missao_com_a_build_dele() -> void:
	_field(1)
	_teach(_member(4), &"front", 2)
	_member(4).shot.set_reload_time(0.75)
	Session.store_squad(_squad)
	Session.store(_player)
	_squad.free()
	_player.free()
	_field(1)
	assert_eq(_member(4).skills.learned.level(&"front"), 2)
	assert_eq(_member(4).shot.reload_time, 0.75)
	assert_eq(_member(4).damageable.max_health, 135.0)
	assert_eq(_member(4).damageable.health, 135.0)


func test_formacao_aumenta_o_bonus() -> void:
	_field(2)
	_member(1).get_node("Brain").process_mode = Node.PROCESS_MODE_DISABLED
	_player.global_position = Vector3(2, 0, 2)
	await wait_physics_frames(150)
	var before: float = _player.squad_speed
	assert_gt(before, 1.0)
	_teach(_member(1), &"formation")
	await wait_physics_frames(2)
	assert_almost_eq(_player.squad_speed - 1.0, (before - 1.0) * 1.5, 0.001)


func test_moral_com_ordem_aumenta_o_dano_por_um_tempo() -> void:
	_field(3)
	_freeze_allies()
	var bonus: float = _teach(_member(1), &"morale")
	assert_eq(_player.skills.power(), 1.0)
	_squad.orders.give(SquadOrders.Kind.DEFEND)
	assert_almost_eq(_player.skills.power(), 1.0 + bonus, 0.001)
	await wait_physics_frames(AgentAbility.RALLY_FRAMES + 2)
	assert_eq(_player.skills.power(), 1.0)


func test_comando_so_vale_sob_ordem() -> void:
	_field(3)
	_teach(_member(1), &"command", 3)
	var mind: AgentBrain = _member(4).get_node("Brain")
	assert_eq(mind._looseness(), 1.0)
	_squad.orders.give(SquadOrders.Kind.ADVANCE)
	assert_almost_eq(mind._looseness(), 0.45, 0.001)


func test_furtivo_some_e_o_tiro_escondido_fere_mais() -> void:
	_field(2)
	_freeze_allies()
	var bonus: float = _teach(_player, &"stealth")
	var enemy: EnemyCube = _enemy(Vector3(0, 0, -8))
	enemy.set_physics_process(false)
	await wait_physics_frames(AgentSkills.HIDE_FRAMES + 3)
	assert_true(_player.skills.is_hidden())
	assert_lt(_player.damageable.aggro, 0.5)
	await _shoot(_player, Vector3.FORWARD)
	assert_almost_eq(_life(enemy), 1000.0 - _player.shot.shot.damage * (1.0 + bonus), 0.1)
	assert_false(_player.skills.is_hidden(), "atirar revela")


func test_tiro_atravessa_inimigo_mas_nao_chega_em_aliado() -> void:
	_field(2)
	_freeze_allies()
	_teach(_player, &"pierce", 2)
	var row: Array[EnemyCube] = []
	for z: float in [-5.0, -7.0]:
		row.append(_enemy(Vector3(0, 0, z)))
		row.back().set_physics_process(false)
	_member(4).global_position = Vector3(0, 0, -9)
	await wait_physics_frames(2)
	await _shoot(_player, Vector3.FORWARD)
	assert_lt(_life(row[0]), 1000.0)
	assert_lt(_life(row[1]), 1000.0)
	assert_eq(_member(4).damageable.health, 100.0)


func test_marcado_sofre_mais_de_todos() -> void:
	_field(2)
	_freeze_allies()
	var bonus: float = _teach(_player, &"mark")
	var enemy: EnemyCube = _enemy(Vector3(0, 0, -8))
	enemy.set_physics_process(false)
	await wait_physics_frames(2)
	await _shoot(_player, Vector3.FORWARD)
	var before: float = _life(enemy)
	var dmg: Damageable = enemy.get_node("Damageable")
	dmg.take_hit(PISTOL, Vector3.FORWARD, Vector3.ZERO)
	assert_almost_eq(before - dmg.health, PISTOL.damage * (1.0 + bonus), 0.01)


func test_suprimento_cura_e_enche_a_reserva() -> void:
	_field(3)
	_freeze_allies()
	var life: float = _teach(_player, &"base")
	_member(4).damageable.health = 40.0
	_member(4).shot.magazine.reserve = 0
	var ability: AgentAbility = _player.get_node("Ability")
	ability.request()
	ability.request()
	assert_eq(_member(4).damageable.health, 40.0 + life, "uma vez por espera")
	assert_false(_member(4).shot.needs_ammo())


func test_sobrecarga_paralisa_e_corta_o_golpe() -> void:
	_field(3)
	_freeze_allies()
	_teach(_player, &"jam")
	var enemy: EnemyCube = _enemy(Vector3(0, 0, -2))
	await wait_until(enemy.is_attacking, 4.0)
	(_player.get_node("Ability") as AgentAbility).request()
	assert_false(enemy.is_attacking())
	await wait_physics_frames(30)
	assert_false(enemy.is_attacking())
	assert_lt(Vector2(enemy.velocity.x, enemy.velocity.z).length(), 0.1)


func test_supressao_deixa_lento() -> void:
	_field(4)
	_freeze_allies()
	_teach(_player, &"pressure", 3)
	var enemy: EnemyCube = _enemy(Vector3(0, 0, -20))
	await wait_physics_frames(80)
	var full: float = enemy.velocity.length()
	_player.skills.after_shot(enemy.get_node("Damageable") as Damageable)
	await wait_physics_frames(20)
	assert_lt(enemy.velocity.length(), full * 0.75)


func test_granada_estoura_e_fere_aliado_perto() -> void:
	_field(4)
	_freeze_allies()
	var damage: float = _teach(_player, &"grenade")
	var enemy: EnemyCube = _enemy(Vector3(0, 0, -6))
	enemy.set_physics_process(false)
	_member(2).global_position = Vector3(1.2, 0, -6)
	await wait_physics_frames(2)
	(_player.get_node("Ability") as AgentAbility).request()
	assert_eq(_life(enemy), 1000.0, "dá tempo de sair")
	await wait_physics_frames(Grenade.FUSE + 3)
	assert_almost_eq(_life(enemy), 1000.0 - damage, 0.1)
	assert_lt(_member(2).damageable.health, 100.0)


func test_cura_em_area_e_doenca_no_nivel_tres() -> void:
	_field(5)
	_freeze_allies()
	var extra: float = _teach(_player, &"heal", 3)
	var sick: AgentCube = _member(3)
	sick.gas.state.disease = load("res://data/disease_thin.tres")
	sick.damageable.health = 30.0
	_member(2).global_position = sick.global_position + Vector3(1, 0, 0)
	_member(2).damageable.health = 35.0
	(_player.get_node("Ability") as AgentAbility).request()
	assert_eq(sick.damageable.health, 60.0 + extra)
	assert_eq(_member(2).damageable.health, 65.0 + extra)
	assert_null(sick.gas.state.disease)


func test_reanimacao_e_mais_rapida_e_devolve_mais_vida() -> void:
	_field(5)
	_freeze_allies()
	var quick: float = _teach(_player, &"revive", 3)
	var fallen: AgentCube = _member(2)
	fallen.global_position = _player.global_position + Vector3(1.2, 0, 0)
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	hit.hitstop_frames = 0
	fallen.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	await wait_physics_frames(int(_squad.data.revive_frames * (1.0 - quick)) + 4)
	assert_false(fallen.is_down())
	assert_almost_eq(fallen.damageable.health, 100.0 * (0.4 + quick * 0.7), 0.1)


func test_quimica_barateia_o_gas_da_equipe() -> void:
	_field(1)
	var cut: float = _teach(_member(5), &"chem")
	await wait_physics_frames(2)
	_player.gas.state.use()
	var cost: float = _player.gas.state.settings.health_cost
	assert_almost_eq(_player.gas.state.max_fraction, 1.0 - cost * (1.0 - cut), 0.001)
