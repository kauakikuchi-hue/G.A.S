extends GutTest
## Gás: sorteio, custo na vida máxima e os poderes.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const DUMMY: GDScript = preload("res://systems/combat/damageable.gd")

var _settings: GasSettings = load("res://data/gas.tres")
var _agent: AgentCube


func before_each() -> void:
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)


func _gas() -> AgentGas:
	return _agent.get_node("Gas") as AgentGas


func _target(pos: Vector3, team: Damageable.Team) -> Damageable:
	var body: Node3D = Node3D.new()
	var dmg: Damageable = DUMMY.new()
	dmg.team = team
	body.position = pos
	body.add_child(dmg)
	add_child_autofree(body)
	return dmg


func _use(power: String) -> void:
	_gas().state.power = load("res://data/power_%s.tres" % power)
	_gas().request()
	await wait_physics_frames(_settings.inhale_frames + 4)


func test_poder_sorteado_e_sempre_do_corpo() -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var state: GasState = GasState.new(_settings)
	var seen: Dictionary = {}
	for i: int in 100:
		state.new_run(rng)
		assert_true(state.body.powers.has(state.power))
		seen[state.power.display_name] = true
	assert_eq(seen.size(), 8, "os oito poderes aparecem")


func test_usos_e_vida_maxima_da_run() -> void:
	var state: GasState = GasState.new(_settings)
	state.new_run(RandomNumberGenerator.new())
	assert_false(state.revealed)
	for i: int in 3:
		assert_true(state.use())
	assert_true(state.revealed)
	assert_false(state.use(), "acabaram os usos")
	assert_almost_eq(state.max_fraction, 0.55, 0.001)
	var power: GasPower = state.power
	state.start_mission()
	assert_eq(state.uses_left, 3)
	assert_almost_eq(state.max_fraction, 0.55, 0.001, "missão nova não devolve a vida")
	assert_eq(state.power, power, "o poder é o mesmo na run")


func test_gas_nunca_zera_a_vida_maxima() -> void:
	var state: GasState = GasState.new(_settings)
	state.new_run(RandomNumberGenerator.new())
	for i: int in 20:
		state.start_mission()
		state.use()
	assert_gt(state.max_fraction, 0.0)


func test_uso_baixa_o_maximo_e_a_cura_respeita() -> void:
	var dmg: Damageable = _agent.damageable
	_gas().request()
	assert_eq(dmg.max_health, 85.0)
	assert_eq(dmg.health, 85.0)
	dmg.heal(50.0)
	assert_eq(dmg.health, 85.0)
	_agent.new_recruit()
	assert_eq(dmg.max_health, 100.0, "recruta novo vem inteiro")
	assert_eq(_gas().state.uses_left, 3)


func test_nao_gasta_outro_uso_com_poder_ativo() -> void:
	await _use("shell")
	assert_true(_gas().is_active())
	_gas().request()
	assert_eq(_gas().state.uses_left, 2)


func test_casca_reduz_o_dano_e_acaba() -> void:
	await _use("shell")
	var dmg: Damageable = _agent.damageable
	var hit: AttackData = AttackData.new()
	hit.damage = 20.0
	hit.hitstop_frames = 0
	dmg.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_almost_eq(dmg.health, 82.0, 0.01)
	await wait_physics_frames(_gas().state.power.duration_frames + 3)
	assert_false(_gas().is_active())
	assert_eq(dmg.damage_multiplier, 1.0)


func test_pulso_fere_inimigo_e_aliado_perto() -> void:
	var enemy: Damageable = _target(Vector3(2, 0, 0), Damageable.Team.ENEMY)
	var ally: Damageable = _target(Vector3(0, 0, 2), Damageable.Team.AGENT)
	var far: Damageable = _target(Vector3(9, 0, 0), Damageable.Team.ENEMY)
	await _use("pulse")
	assert_lt(enemy.health, 100.0)
	assert_lt(ally.health, 100.0, "fogo amigo")
	assert_eq(far.health, 100.0)


func test_descarga_so_acerta_o_inimigo_mais_perto() -> void:
	var near: Damageable = _target(Vector3(3, 0, 0), Damageable.Team.ENEMY)
	var far: Damageable = _target(Vector3(5, 0, 0), Damageable.Team.ENEMY)
	var ally: Damageable = _target(Vector3(1, 0, 0), Damageable.Team.AGENT)
	await _use("discharge")
	assert_lt(near.health, 100.0)
	assert_eq(far.health, 100.0)
	assert_eq(ally.health, 100.0)


func test_parede_segura_a_descarga() -> void:
	var wall: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.4, 3, 4)
	shape.shape = box
	wall.add_child(shape)
	wall.position = Vector3(1.8, 0, 0)
	add_child_autofree(wall)
	var enemy: Damageable = _target(Vector3(3, 0, 0), Damageable.Team.ENEMY)
	await _use("discharge")
	assert_eq(enemy.health, 100.0)


func test_vulto_fere_uma_vez_por_esquiva_e_nao_espera() -> void:
	var dodge: AgentDodge = _agent.get_node("Dodge")
	await _use("wraith")
	assert_gt(_agent.speed_multiplier, 1.0)
	var pos: Vector3 = _agent.global_position + _agent.facing() * 1.5
	var enemy: Damageable = _target(pos, Damageable.Team.ENEMY)
	dodge.request()
	await wait_physics_frames(dodge.data.frames + 3)
	assert_eq(enemy.health, 82.0)
	dodge.request()
	await wait_physics_frames(3)
	assert_true(_agent.is_dodging(), "sem espera entre esquivas")


func test_cair_corta_o_poder_e_vem_recruta_novo() -> void:
	await _use("wraith")
	var hit: AttackData = AttackData.new()
	hit.damage = 500.0
	hit.hitstop_frames = 0
	_agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_false(_gas().is_active())
	assert_eq(_agent.speed_multiplier, 1.0)
	await wait_physics_frames(_agent.stats.respawn_frames + 4)
	assert_eq(_agent.damageable.max_health, 100.0)
	assert_eq(_gas().state.uses_left, 3)


func test_doenca_fica_ate_o_antidoto_ou_o_recruta_novo() -> void:
	var settings: GasSettings = _settings.duplicate() as GasSettings
	settings.disease_chance = 1.0
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	var state: GasState = GasState.new(settings)
	state.new_run(rng)
	assert_eq(state.speed(), 1.0)
	assert_true(state.roll_disease(rng))
	var slow: bool = state.speed() < 1.0
	assert_true(slow or state.aim_spread_deg() > 0.0 or state.damage_taken() > 1.0)
	assert_false(state.roll_disease(rng), "uma doença por vez")
	state.start_mission()
	assert_not_null(state.disease, "continua entre missões")
	state.cure()
	assert_null(state.disease)
	state.roll_disease(rng)
	state.new_run(rng)
	assert_null(state.disease, "o recruta novo chega saudável")


func test_cada_corpo_tem_a_sua_doenca() -> void:
	var names: Array[String] = []
	for body: BodyType in _settings.body_types:
		assert_not_null(body.disease, body.display_name)
		assert_false(names.has(body.disease.display_name))
		names.append(body.disease.display_name)


func test_tres_corpos_e_oito_poderes_diferentes() -> void:
	var names: Dictionary = {}
	for body: BodyType in _settings.body_types:
		for power: GasPower in body.powers:
			names[power.display_name] = true
	assert_eq(_settings.body_types.size(), 3)
	assert_eq(names.size(), 8)


func test_arrasto_puxa_o_inimigo() -> void:
	var enemy: EnemyCube = (load("res://enemies/enemy_cube.tscn") as PackedScene).instantiate()
	enemy.position = Vector3(4, 0, 0)
	add_child_autofree(enemy)
	enemy.set_physics_process(false)
	await _use("drag")
	assert_lt(enemy.velocity.x, -5.0, "vem na direção do agente")


func test_rastro_fere_quem_pisa_menos_o_dono() -> void:
	var enemy: Damageable = _target(Vector3(0.5, 0, 0), Damageable.Team.ENEMY)
	var ally: Damageable = _target(Vector3(-0.5, 0, 0), Damageable.Team.AGENT)
	await _use("trail")
	assert_lt(enemy.health, 100.0)
	assert_lt(ally.health, 100.0, "fogo amigo")
	assert_eq(_agent.damageable.health, _agent.damageable.max_health)


func test_nevoa_desvia_a_atencao_e_devolve_no_fim() -> void:
	var ally: Damageable = _target(Vector3(9, 0, 0), Damageable.Team.AGENT)
	var from: Vector3 = Vector3(3, 0, 0)
	var nodes: Array[Node] = [_agent.damageable, ally]
	assert_eq(EnemyCube.nearest_agent(from, nodes, 40.0), _agent.damageable)
	await _use("mist")
	assert_eq(EnemyCube.nearest_agent(from, nodes, 40.0), ally)
	_gas().cancel()
	assert_eq(_agent.damageable.aggro, _agent.stats.ally_aggro)


func test_sangria_fere_e_cura() -> void:
	_agent.damageable.health = 50.0
	var enemy: Damageable = _target(Vector3(2, 0, 0), Damageable.Team.ENEMY)
	await _use("drain")
	assert_eq(enemy.health, 94.0)
	assert_eq(_agent.damageable.health, 54.0)


func test_pele_fina_sofre_mais() -> void:
	_gas().state.disease = load("res://data/disease_thin.tres")
	await wait_physics_frames(2)
	var hit: AttackData = AttackData.new()
	hit.damage = 20.0
	hit.hitstop_frames = 0
	_agent.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	assert_almost_eq(_agent.damageable.health, 76.0, 0.01)
