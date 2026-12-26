extends GutTest
## O corpo reage ao gás: cada reação muda o que o poder faz.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const GRUNT: PackedScene = preload("res://enemies/enemy_cube.tscn")
const SHOOTER: PackedScene = preload("res://enemies/enemy_shooter.tscn")
const BRUTE: PackedScene = preload("res://enemies/enemy_brute.tscn")
const SHOT: AttackData = preload("res://data/attack_enemy_shot.tres")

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


func _hit(damage: float, shot: bool = false) -> AttackData:
	var hit: AttackData = AttackData.new()
	hit.damage = damage
	hit.hitstop_frames = 0
	hit.knockback = 0.0
	hit.is_shot = shot
	return hit


func _strike(by: EnemyCube, hit: AttackData) -> void:
	var way: Vector3 = (_agent.global_position - by.global_position).normalized()
	_agent.damageable.take_hit(hit, way, _agent.global_position, 1.0, by)


func test_dezenove_com_duas_por_poder_e_tres_gerais() -> void:
	var count: Dictionary[String, int] = {}
	for reaction: GasReaction in GasReaction.all():
		assert_not_null(reaction)
		assert_true(reaction.id in GasReaction.IDS, reaction.title)
		assert_ne(reaction.title, "")
		assert_between(reaction.effect.length(), 10, 78, reaction.title)
		assert_true(ResourceLoader.exists("res://ui/paper/cards/%s.jpg" % reaction.id))
		var key: String = reaction.power.display_name if reaction.power else ""
		count[key] = count.get(key, 0) + 1
	assert_eq(count.size(), 9)
	for key: String in count:
		assert_eq(count[key], 2 if key else 3, key)


func test_sem_reacao_o_poder_e_o_de_sempre() -> void:
	var enemy: EnemyCube = _enemy(Vector3(3, 0, 0))
	await _use("drag")
	assert_eq(enemy._stagger_left, enemy.stats.stagger_frames)
	assert_false(_agent.damageable.ward.is_valid())


func test_arroto_derruba_mutante_e_colega_quando_o_poder_acaba() -> void:
	var enemy: EnemyCube = _enemy(Vector3(2, 0, 0))
	var mate: AgentCube = _ally(Vector3(0, 0, 2))
	var life: float = enemy.life.health
	await _use("shell", [&"burp"])
	assert_false(enemy.life.is_fallen())
	_agent.gas._frame = _agent.gas.duration() - 1
	await wait_physics_frames(2)
	assert_true(enemy.life.is_fallen(), "no chão")
	assert_true(mate.bind.is_dazed(), "aliado também")
	enemy.set_physics_process(true)
	await wait_physics_frames(AgentBind.DAZE_LIMIT + 2)
	assert_false(mate.bind.is_held())
	await wait_physics_frames(60)
	assert_true(enemy.is_alive(), "levanta")
	assert_almost_eq(enemy.life.health, life, 0.1, "com a vida que tinha")


func test_quem_nao_cambaleia_so_atordoa() -> void:
	var brute: EnemyCube = _enemy(Vector3(2, 0, 0), BRUTE)
	GasReaction.knock_down(brute.life, Vector3.RIGHT, 90)
	assert_false(brute.life.is_fallen())
	assert_true(brute.is_staggered())


func test_contagio_da_metade_do_tempo_e_de_graca() -> void:
	var near: AgentCube = _ally(Vector3(3, 0, 0))
	var far: AgentCube = _ally(Vector3(4, 0, 0))
	var uses: int = near.gas.state.uses_left
	await _use("shell", [&"contagion"])
	assert_true(near.gas.is_active())
	assert_false(far.gas.is_active(), "só o mais perto")
	assert_eq(near.gas.duration(), _agent.gas.duration() / 2)
	assert_eq(near.gas.state.uses_left, uses)
	assert_eq(near.damageable.max_health, 100.0)
	assert_lt(near.damageable.damage_multiplier, 1.0, "é o mesmo poder")


func test_vicio_estica_ate_dobrar() -> void:
	var base: int = (load("res://data/power_shell.tres") as GasPower).duration_frames
	await _use("shell", [&"craving"])
	_enemy(Vector3(3, 0, 0)).life.finish()
	_enemy(Vector3(12, 0, 0)).life.finish()
	await wait_physics_frames(2)
	assert_eq(_agent.gas.duration(), base + 60, "um perto, um longe")
	for i: int in 12:
		_enemy(Vector3(3, 0, 1)).life.finish()
	await wait_physics_frames(2)
	assert_eq(_agent.gas.duration(), base * 2)


func test_corrente_salta_para_mais_dois() -> void:
	var all: Array[EnemyCube] = []
	for x: float in [3.0, 6.0, 9.0, 12.0]:
		all.append(_enemy(Vector3(x, 0, 0)))
	await _use("discharge", [&"chain"])
	for i: int in 3:
		assert_lt(all[i].life.health, all[i].life.max_health, "salto %d" % i)
	assert_eq(all[3].life.health, all[3].life.max_health)


func test_para_raios_devolve_em_quem_bateu() -> void:
	var enemy: EnemyCube = _enemy(Vector3(10, 0, 0))
	await _use("discharge", [&"rod"])
	assert_eq(enemy.life.health, enemy.life.max_health)
	_strike(enemy, _hit(5.0))
	await wait_physics_frames(2)
	assert_lt(enemy.life.health, enemy.life.max_health)
	assert_eq(enemy.life.last_attacker, _agent)


func test_amontoado_atordoa_sem_parar_o_puxao() -> void:
	var enemy: EnemyCube = _enemy(Vector3(4, 0, 0))
	await _use("drag", [&"pile"])
	assert_gt(enemy._stagger_left, enemy.stats.stagger_frames)
	assert_lt(enemy.velocity.x, -5.0)


func test_escudo_de_gente_leva_o_tiro() -> void:
	var pulled: EnemyCube = _enemy(Vector3(2, 0, 0), BRUTE)
	var shooter: EnemyCube = _enemy(Vector3(0, 0, 9), SHOOTER)
	await _use("drag", [&"human_shield"])
	var mine: float = _agent.damageable.health
	var his: float = pulled.life.health
	_strike(shooter, _hit(20.0, true))
	assert_eq(_agent.damageable.health, mine)
	assert_almost_eq(pulled.life.health, his - 20.0, 0.1)
	_strike(shooter, _hit(5.0))
	assert_almost_eq(_agent.damageable.health, mine - 5.0, 0.1, "golpe de perto não é tiro")


func test_transfusao_cura_o_aliado_mais_ferido() -> void:
	var hurt: AgentCube = _ally(Vector3(0, 0, 4))
	var fine: AgentCube = _ally(Vector3(0, 0, 3))
	hurt.damageable.health = 30.0
	fine.damageable.health = 90.0
	_agent.damageable.health = 50.0
	_enemy(Vector3(2, 0, 0))
	await _use("drain", [&"transfusion"])
	assert_eq(_agent.damageable.health, 54.0)
	assert_eq(hurt.damageable.health, 34.0)
	assert_eq(fine.damageable.health, 90.0)


func test_gula_devolve_vida_maxima_ate_cinco_por_cento() -> void:
	for x: float in [1.5, -1.5]:
		_enemy(Vector3(x, 0, 0), BRUTE)
	await _use("drain", [&"gluttony"])
	assert_almost_eq(_agent.gas.state.max_fraction, 0.9, 0.001, "5% e nada mais")
	assert_almost_eq(_agent.damageable.max_health, 90.0, 0.1)
	await wait_physics_frames(40)
	assert_almost_eq(_agent.gas.state.max_fraction, 0.9, 0.001)


func test_sosia_chama_os_inimigos_e_some_com_o_poder() -> void:
	await _use("mist", [&"decoy"])
	_agent.global_position = Vector3(6, 0, 0)
	_ally(Vector3(4, 0, 0))
	var nodes: Array[Node] = get_tree().get_nodes_in_group(Damageable.GROUP)
	var found: Damageable = EnemyCube.nearest_agent(Vector3(5, 0, 3), nodes, 40.0)
	assert_true(found.body() is GasDecoy)
	assert_false(found.can_be_hit(), "bate em fumaça")
	_agent.gas.cancel()
	assert_false(found.is_alive())
	await wait_physics_frames(GasDecoy.FADE_FRAMES + 3)
	assert_false(is_instance_valid(found))


func test_facada_atordoa_so_no_primeiro_golpe() -> void:
	var enemy: EnemyCube = _enemy(Vector3(1, 0, 0), BRUTE)
	await _use("mist", [&"stab"])
	_agent.shot.fired.emit(enemy.life)
	assert_false(enemy.is_staggered(), "tiro não é facada")
	var blade: AgentAttack = _agent.get_node("Attack")
	blade.hit_landed.emit(enemy.life)
	assert_gt(enemy._stagger_left, 60)
	enemy._stagger_left = 0
	blade.hit_landed.emit(enemy.life)
	assert_false(enemy.is_staggered())


func test_eco_repete_a_onda_no_mesmo_lugar() -> void:
	var enemy: EnemyCube = _enemy(Vector3(3, 0, 0), BRUTE)
	await _use("pulse", [&"echo"])
	var first: float = enemy.life.health
	assert_lt(first, enemy.life.max_health)
	_agent.global_position = Vector3(-20, 0, 0)
	await wait_physics_frames(34)
	assert_lt(enemy.life.health, first, "o agente já saiu, a onda não")


func test_rebatida_devolve_o_tiro() -> void:
	var shooter: EnemyCube = _enemy(Vector3(9, 0, 0), SHOOTER)
	await _use("pulse", [&"rebound"])
	var mine: float = _agent.damageable.health
	_strike(shooter, _hit(9.0, true))
	assert_eq(_agent.damageable.health, mine)
	await wait_physics_frames(2)
	assert_almost_eq(shooter.life.health, shooter.life.max_health - 9.0, 0.1)


func test_espinhos_devolvem_o_que_a_casca_segurou() -> void:
	var enemy: EnemyCube = _enemy(Vector3(1.5, 0, 0), BRUTE)
	var far: EnemyCube = _enemy(Vector3(9, 0, 0), BRUTE)
	await _use("shell", [&"thorns"])
	_strike(enemy, _hit(20.0))
	_strike(far, _hit(20.0))
	await wait_physics_frames(2)
	assert_almost_eq(enemy.life.health, enemy.life.max_health - 17.0, 0.1)
	assert_eq(far.life.health, far.life.max_health, "só quem bate de perto")
