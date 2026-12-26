extends GutTest
## Ordem na luta: vagas da equipe toda, jogador parado, aliados que seguram e dano de aliado.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const HENCHMAN: PackedScene = preload("res://enemies/enemy_henchman_big.tscn")
const LIGHT: AttackData = preload("res://data/attack_light.tres")
const SQUAD: SquadData = preload("res://data/squad.tres")
const BRAIN: BrainData = preload("res://data/brain.tres")
const FIGHT: FightData = preload("res://data/fight.tres")

var _squad: Squad


func before_each() -> void:
	seed(5)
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
	for agent: AgentCube in _squad.members:
		_mind(agent).set_physics_process(false)
		agent.damageable.revive(100000.0)


func _mind(agent: AgentCube) -> AgentBrain:
	return agent.get_node("Brain") as AgentBrain


func _member(number: int) -> AgentCube:
	for agent: AgentCube in _squad.members:
		if agent.number() == number:
			return agent
	return null


func _enemy(scene: PackedScene, at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	enemy.place_asleep(0.0)
	enemy.wake()
	enemy.life.revive(100000.0)
	return enemy


func _strikers() -> int:
	var total: int = 0
	for node: Node in get_children():
		if node is EnemyCube and (node as EnemyCube).is_attacking():
			total += 1
	return total


func test_nunca_mais_de_tres_golpes_na_equipe_inteira() -> void:
	for i: int in 7:
		var spot: Vector3 = Vector3(4, 0, 0).rotated(Vector3.UP, i * TAU / 7.0)
		_enemy(BRUTE if i % 3 == 0 else CHASER, spot)
	var most: int = 0
	for i: int in 300:
		await wait_physics_frames(1)
		most = maxi(most, _strikers())
	assert_eq(most, 3)


func test_graus_altos_deixam_mais_gente_atacar() -> void:
	var table: GradeTable = GradeTable.load_table()
	var counts: Array[int] = []
	for letter: String in ["F", "E", "D", "C", "B", "A"]:
		counts.append(table.of_tag("1" + letter).strikers)
	assert_eq(counts, [3, 3, 4, 4, 5, 5] as Array[int])


func test_chefe_nao_gasta_vaga() -> void:
	var slots: StrikeSlots = _squad.strikes
	slots.limit = 0
	var boss: EnemyCube = _enemy(HENCHMAN, Vector3(2, 0, 0))
	await wait_until(boss.is_attacking, 3.0)
	assert_true(boss.is_attacking())
	assert_eq(slots.count(), 0)


func test_quem_morre_devolve_a_vaga() -> void:
	var slots: StrikeSlots = StrikeSlots.new()
	slots.limit = 1
	var target: Damageable = _squad.player.damageable
	var one: Node = Node.new()
	var two: Node = autofree(Node.new())
	assert_true(slots.claim(one, target))
	assert_true(slots.claim(one, target), "quem já tem a vaga continua com ela")
	assert_false(slots.claim(two, target))
	one.free()
	assert_true(slots.claim(two, target))


func test_vaga_guardada_para_quem_esta_parado() -> void:
	var slots: StrikeSlots = StrikeSlots.new()
	slots.limit = 2
	slots.reserved = _squad.player.damageable
	var nodes: Array[Node] = [autofree(Node.new()), autofree(Node.new()), autofree(Node.new())]
	assert_true(slots.claim(nodes[0], _member(4).damageable))
	assert_false(slots.claim(nodes[1], _member(4).damageable), "a última é de quem está parado")
	assert_true(slots.claim(nodes[1], slots.reserved))
	assert_false(slots.claim(nodes[2], slots.reserved))


func test_parado_na_luta_chama_a_atencao_ate_agir() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(9, 0, 0))
	enemy.set_physics_process(false)
	await wait_physics_frames(FIGHT.idle_frames - 30)
	assert_eq(_squad.player.damageable.aggro, 1.0)
	_squad.player.move_intent = Vector3.FORWARD
	await wait_physics_frames(60)
	assert_eq(_squad.player.damageable.aggro, FIGHT.idle_aggro, "só andar não conta")
	assert_eq(_squad.strikes.reserved, _squad.player.damageable)
	assert_eq(enemy.hold.idle_player, _squad.player)
	_squad.player._attack.request()
	await wait_physics_frames(3)
	assert_eq(_squad.player.damageable.aggro, 1.0)
	assert_null(_squad.strikes.reserved)
	assert_null(enemy.hold.idle_player)


func test_sem_luta_ficar_parado_nao_muda_nada() -> void:
	await wait_physics_frames(FIGHT.idle_frames + 30)
	assert_eq(_squad.player.damageable.aggro, 1.0)
	assert_false(_member(4).idle.is_idle())


func test_cada_aliado_segura_um_mutante_diferente() -> void:
	var enemies: Array[EnemyCube] = []
	for x: float in [-4.0, 0.0, 4.0]:
		enemies.append(_enemy(CHASER, Vector3(x, 0, -6)))
		enemies[-1].set_physics_process(false)
	var chosen: Array[Damageable] = []
	for number: int in [2, 3, 4]:
		chosen.append(_mind(_member(number))._choose_target())
	for enemy: EnemyCube in enemies:
		assert_has(chosen, enemy.life)
		assert_not_null(enemy.hold.ally)
	# Sobrou o 5: ajuda no mais perto do jogador.
	_squad.player.global_position = Vector3(4, 0, -3)
	assert_eq(_mind(_member(5))._choose_target(), enemies[2].life)


func test_segurado_ataca_quem_segura_ate_o_jogador_bater() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(0, 0, -5))
	enemy.set_physics_process(false)
	_squad.player.global_position = Vector3(0, 0, -3)
	var ally: AgentCube = _member(4)
	ally.global_position = Vector3(6, 0, -5)
	_mind(ally)._choose_target()
	assert_eq(enemy.hold.ally, ally)
	assert_eq(enemy._foe(), ally.damageable)
	enemy.life.take_hit(LIGHT, Vector3.ZERO, Vector3.ZERO, 1.0, _squad.player)
	assert_null(enemy.hold.ally)
	assert_eq(enemy._foe(), _squad.player.damageable)
	assert_false(enemy.hold.may_take(enemy, ally), "agora é do jogador")


func test_aliado_no_chao_solta_quem_segurava() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(0, 0, -5))
	enemy.set_physics_process(false)
	var ally: AgentCube = _member(4)
	_mind(ally)._choose_target()
	var hit: AttackData = AttackData.new()
	hit.damage = 1e9
	ally.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_ne(enemy._foe(), ally.damageable)
	assert_null(enemy.hold.ally)


func test_aliado_causa_metade_do_dano() -> void:
	assert_eq(_squad.player.skills.power(), 1.0)
	assert_eq(_member(4).skills.power(), FIGHT.ally_damage)
	assert_true(_squad.control.take(_member(4)))
	await wait_physics_frames(2)
	assert_eq(_member(4).skills.power(), 1.0)
	assert_eq(_member(1).skills.power(), FIGHT.ally_damage)


func test_sequencia_do_jogador_derruba_o_perseguidor() -> void:
	var total: float = 0.0
	var stats: EnemyStats = load("res://data/enemy_cube_stats.tres")
	for id: String in ["light", "light_2", "heavy"]:
		assert_lt(total, stats.max_health, "só o último derruba")
		total += (load("res://data/attack_%s.tres" % id) as AttackData).damage
	assert_gte(total, stats.max_health)


func test_robo_das_simulacoes_vai_ate_o_caido_e_finaliza() -> void:
	var enemy: EnemyCube = _enemy(CHASER, Vector3(0, 0, -4))
	enemy.life.health = 1.0
	enemy.life.take_hit(LIGHT, Vector3.ZERO, enemy.global_position)
	assert_true(enemy.life.is_fallen())
	_mind(_squad.player).plays_for_player = true
	_mind(_squad.player).set_physics_process(true)
	watch_signals(enemy.life)
	await wait_for_signal(enemy.life.died, 4.0)
	assert_signal_emitted(enemy.life, "died")
	assert_signal_not_emitted(enemy.life, "rose")
