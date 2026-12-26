extends GutTest
## O jogador finaliza o caído com o golpe: alcance, proteção, empurrão e quem pode.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const CHASER: PackedScene = preload("res://enemies/enemy_cube.tscn")
const VILLAIN: PackedScene = preload("res://enemies/enemy_villain.tscn")
const LIGHT: AttackData = preload("res://data/attack_light.tres")

var _agent: AgentCube


func before_each() -> void:
	var body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	body.add_child(shape)
	add_child_autofree(body)
	_agent = _add_agent(Vector3.ZERO)


func after_each() -> void:
	Input.action_release(&"attack")


func _add_agent(at: Vector3) -> AgentCube:
	var agent: AgentCube = AGENT.instantiate()
	agent.is_player = false
	agent.position = at
	add_child_autofree(agent)
	agent.face_now(Vector3.FORWARD)
	return agent


func _fallen(at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = _standing(CHASER, at)
	_drop(enemy)
	return enemy


func _standing(scene: PackedScene, at: Vector3) -> EnemyCube:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = at
	add_child_autofree(enemy)
	enemy.place_asleep(0.0)
	return enemy


func _drop(enemy: EnemyCube) -> void:
	enemy.life.health = 1.0
	enemy.life.take_hit(LIGHT, Vector3.ZERO, enemy.global_position)


func test_finaliza_quem_esta_na_frente_no_quadro_do_impacto() -> void:
	var enemy: EnemyCube = _fallen(Vector3(0, 0, -1.8))
	watch_signals(enemy.life)
	assert_true(_agent.finish.try_start())
	assert_true(_agent.finish.is_active())
	assert_true(enemy.fall.held)
	assert_true(_agent.is_busy())
	await wait_physics_frames(AgentFinish.DATA.impact_frame - 2)
	assert_signal_not_emitted(enemy.life, "died")
	await wait_physics_frames(6)
	assert_signal_emit_count(enemy.life, "died", 1)


func test_longe_de_costas_ou_de_pe_nao_finaliza() -> void:
	var far: EnemyCube = _fallen(Vector3(0, 0, -4))
	assert_false(_agent.finish.try_start(), "longe")
	far.queue_free()
	var behind: EnemyCube = _fallen(Vector3(0, 0, 1.8))
	assert_false(_agent.finish.try_start(), "de costas")
	behind.queue_free()
	_standing(CHASER, Vector3(0, 0, -1.8))
	assert_false(_agent.finish.try_start(), "ainda de pé")


func test_aliado_da_ia_nunca_finaliza() -> void:
	_fallen(Vector3(0, 0, -1.8))
	_agent.driven = false
	assert_false(_agent.finish.try_start())


func test_protegido_do_comeco_ate_depois_do_fim() -> void:
	_fallen(Vector3(0, 0, -1.8))
	_agent.finish.try_start()
	await wait_physics_frames(2)
	_agent.damageable.take_hit(LIGHT, Vector3.ZERO, Vector3.ZERO)
	assert_eq(_agent.damageable.health, _agent.damageable.max_health)
	# Trocou de agente no meio: termina do mesmo jeito.
	_agent.driven = false
	var all: int = AgentFinish.DATA.frames + AgentFinish.DATA.hitstop
	await wait_physics_frames(all)
	assert_false(_agent.finish.is_active())
	assert_true(_agent.damageable.shielded)
	await wait_physics_frames(AgentFinish.DATA.guard_after + 2)
	assert_false(_agent.damageable.shielded)
	assert_false(_agent.is_busy())


func test_impacto_empurra_os_comuns_e_nao_o_chefe() -> void:
	_fallen(Vector3(0, 0, -1.8))
	var near: EnemyCube = _standing(CHASER, Vector3(1.4, 0, -2.6))
	var boss: EnemyCube = _standing(VILLAIN, Vector3(-1.6, 0, -2.9))
	await wait_physics_frames(2)
	_agent.finish.try_start()
	await wait_until(near.is_staggered, 1.0)
	assert_true(near.is_staggered())
	assert_false(boss.is_staggered())


func test_so_um_agente_por_caido() -> void:
	_fallen(Vector3(0, 0, -1.6))
	var other: AgentCube = _add_agent(Vector3(0.8, 0, 0))
	assert_true(_agent.finish.try_start())
	assert_false(other.finish.try_start())


func test_o_botao_do_golpe_finaliza_so_com_aperto_depois_da_queda() -> void:
	_agent.is_player = true
	var enemy: EnemyCube = _standing(CHASER, Vector3(0, 0, -1.6))
	enemy.life.max_health = 1000.0
	enemy.life.health = 1000.0
	await wait_physics_frames(2)
	Input.action_press(&"attack")
	await wait_physics_frames(2)
	Input.action_release(&"attack")
	_agent._attack.request()
	_drop(enemy)
	await wait_physics_frames(30)
	assert_false(_agent.finish.is_active(), "o aperto guardado vira golpe comum")
	assert_true(enemy.life.is_fallen())
	assert_true(enemy.fall.is_wanted(), "a marca avisa que dá para finalizar")
	Input.action_press(&"attack")
	await wait_physics_frames(2)
	assert_true(_agent.finish.is_active())
	assert_false(_agent.is_attacking())


func test_nao_esquiva_nem_golpeia_no_meio() -> void:
	_fallen(Vector3(0, 0, -1.6))
	_agent.finish.try_start()
	await wait_physics_frames(3)
	_agent._attack.request()
	_agent._dodge.request()
	await wait_physics_frames(4)
	assert_true(_agent.finish.is_active())
	assert_false(_agent.is_attacking())
	assert_false(_agent.is_dodging())


func test_todo_corpo_tem_a_animacao_no_tempo_certo() -> void:
	var clips: Array[StringName] = []
	for file: String in DirAccess.get_files_at("res://data/finishers"):
		var each: FinisherData = load("res://data/finishers/" + file) as FinisherData
		if not each.shoots:
			clips.append(each.clip)
	assert_has(clips, &"finish_1", "a coronhada continua pronta, para ser vendida")
	for path: String in ["agent_1/agent_1.glb", "agent_2/agent_2.glb", "agent_4/agent_4.glb"]:
		var body: Node = (load("res://agents/" + path) as PackedScene).instantiate()
		autofree(body)
		var player: AnimationPlayer = body.get_node("AnimationPlayer")
		for clip: StringName in clips:
			assert_true(player.has_animation(clip), path)
			if player.has_animation(clip):
				var length: float = AgentFinish.DATA.frames / 60.0
				assert_almost_eq(player.get_animation(clip).length, length, 0.02, path)


func test_de_fabrica_e_um_tiro_da_arma_na_mao_que_nao_gasta_bala() -> void:
	assert_true(_agent.finish.finisher.shoots)
	for number: int in [1, 2, 4]:
		_agent.tag = "%dA" % number
		_agent.shot.equip_for_number(number)
		var weapon: WeaponMagazine = _agent.shot.magazine
		assert_eq(_agent.finish.sound(), weapon.data.sound)
		weapon.rounds = 0
		var enemy: EnemyCube = _fallen(Vector3(0, 0, -1.8))
		watch_signals(_agent.finish)
		assert_true(_agent.finish.try_start(), "arma vazia finaliza do mesmo jeito")
		await wait_physics_frames(AgentFinish.DATA.impact_frame - 2)
		assert_signal_emit_count(_agent.finish, "fired", 0)
		await wait_physics_frames(5)
		assert_signal_emit_count(_agent.finish, "fired", 1)
		assert_eq(weapon.rounds, 0)
		assert_false(is_instance_valid(enemy) and enemy.is_alive())
		await wait_until(func() -> bool: return not _agent.finish.is_active(), 2.0)
		_agent.global_position = Vector3.ZERO
		_agent.face_now(Vector3.FORWARD)
		clear_signal_watcher()


func test_a_coronhada_usa_o_som_dela_e_nao_atira() -> void:
	_agent.finish.finisher = load("res://data/finishers/coronha.tres")
	assert_eq(_agent.finish.sound(), &"heavy")
	var enemy: EnemyCube = _fallen(Vector3(0, 0, -1.8))
	watch_signals(_agent.finish)
	_agent.finish.try_start()
	await wait_physics_frames(AgentFinish.DATA.impact_frame + 4)
	assert_false(is_instance_valid(enemy) and enemy.is_alive())
	assert_signal_emit_count(_agent.finish, "fired", 0)


## O dono pediu: o tiro é com o monstro deitado, nunca de joelhos.
func test_o_mutante_continua_deitado_ate_o_tiro() -> void:
	var enemy: EnemyCube = _pushed(CHASER, Vector3(0, 0, -1.6))
	var model: EnemyModel = enemy.get_node("Model")
	await wait_physics_frames(50)
	assert_true(_agent.finish.try_start())
	var clips: Dictionary[StringName, bool] = {}
	for i: int in AgentFinish.DATA.impact_frame + 5:
		if not enemy.life.is_fallen():
			break
		clips[model.clip()] = true
		await get_tree().physics_frame
	assert_eq(clips.keys(), [&"fallen"])
	assert_false(is_instance_valid(enemy) and enemy.life.is_fallen(), "o tiro acabou com ele")


## Vindo de frente, de lado ou colado, para ao lado do tronco e nunca em cima das pernas.
func test_para_ao_lado_do_corpo() -> void:
	var from: Array[Vector3] = [Vector3.ZERO, Vector3(1.4, 0, -2.4), Vector3(-0.4, 0, -2.8)]
	for start: Vector3 in from:
		var enemy: EnemyCube = _pushed(CHASER, Vector3(0, 0, -1.6))
		await wait_physics_frames(50)
		_agent.global_position = start
		_agent.face_now((enemy.global_position - start).normalized())
		assert_true(_agent.finish.try_start(), str(start))
		await wait_physics_frames(_agent.finish.finisher.approach_frames + 3)
		var to: Vector3 = _agent.global_position - enemy.global_position
		to.y = 0.0
		var gap: float = enemy.stats.body_size.x * 0.5 + _agent.finish.finisher.stand_off
		assert_almost_eq(to.length(), gap, 0.12, str(start))
		assert_lt(absf(to.normalized().dot(enemy.drop.toward)), 0.56, str(start))
		assert_gt(_agent.facing().dot(-to.normalized()), 0.98, "de frente para o corpo")
		await wait_until(func() -> bool: return not _agent.finish.is_active(), 2.0)
		enemy = null


## Quem vem dos pés do caído para onde a câmera mostra os dois: atrás do corpo baixo, na frente
## do corpo alto, que esconderia o agente.
func test_a_camera_mostra_o_agente_e_o_corpo() -> void:
	var camera: Vector3 = IsoCamera.compute_offset(0.0, AgentFinish.CAMERA.yaw_deg, 1.0)
	var across: Vector3 = camera.cross(Vector3.UP)
	for path: String in ["enemy_cube", "enemy_villain", "enemy_brute"]:
		for way: Vector3 in [across, -across]:
			_agent.global_position = Vector3.ZERO
			_agent.face_now(way)
			var enemy: EnemyCube = _pushed(load("res://enemies/%s.tscn" % path), way * 1.5, way)
			await wait_physics_frames(50)
			assert_true(_agent.finish.try_start(), path)
			await wait_physics_frames(_agent.finish.finisher.approach_frames + 3)
			var shown: float = (_agent.global_position - enemy.global_position).dot(camera)
			if path == "enemy_brute":
				assert_gt(shown, 0.5, path + ": na frente")
			else:
				assert_lt(shown, -0.5, path + ": atrás")
			await wait_until(func() -> bool: return not _agent.finish.is_active(), 2.0)


func _pushed(scene: PackedScene, at: Vector3, way: Vector3 = Vector3.FORWARD) -> EnemyCube:
	var enemy: EnemyCube = _standing(scene, at)
	enemy.life.health = 1.0
	enemy.life.take_hit(LIGHT, way, enemy.global_position)
	return enemy


## Quem já alcançava o mutante de pé continua alcançando depois que ele tomba para longe.
func test_o_alcance_vale_desde_os_pes_ate_o_corpo() -> void:
	var enemy: EnemyCube = _pushed(CHASER, Vector3(0, 0, -2.4))
	assert_eq(_agent.finish.candidate(), enemy)
	await wait_physics_frames(50)
	assert_lt(enemy.global_position.z, -3.0, "o corpo foi para trás")
	assert_eq(_agent.finish.candidate(), enemy)


## O escudo não pode ficar de pé no caminho do tiro final; de volta à luta, ele o ergue.
func test_o_escudo_do_brutamontes_tomba_com_ele() -> void:
	var brute: EnemyCube = _standing(load("res://enemies/enemy_brute.tscn"), Vector3(0, 0, -2.4))
	await wait_physics_frames(4)
	var top: float = brute.stats.body_size.y * 0.5
	assert_gt(_shield_top(brute), top)
	_drop(brute)
	await wait_physics_frames(30)
	assert_lt(_shield_top(brute), 0.35)
	brute.fall.call_up(1.0)
	await wait_physics_frames(FallClock.RISE_FRAMES + 40)
	assert_gt(_shield_top(brute), top)


func _shield_top(enemy: EnemyCube) -> float:
	var plate: MeshInstance3D = enemy.plate
	return (plate.global_transform * plate.mesh.get_aabb()).end.y


## Pistola, precisão e fuzil: o cano desce até o corpo no chão, alto ou baixo.
func test_o_cano_aponta_para_o_corpo_no_chao() -> void:
	for number: int in [1, 2, 4]:
		for path: String in ["enemy_cube", "enemy_charger", "enemy_brute", "enemy_villain"]:
			var agent: AgentCube = AGENT.instantiate()
			agent.is_player = false
			agent.tag = "%dA" % number
			add_child_autofree(agent)
			agent.global_position = Vector3(30, 0, 0)
			agent.face_now(Vector3.FORWARD)
			var scene: PackedScene = load("res://enemies/%s.tscn" % path)
			var enemy: EnemyCube = _pushed(scene, Vector3(30, 0, -1.9))
			var who: String = "%d em %s" % [number, path]
			await wait_physics_frames(50)
			assert_true(agent.finish.try_start(), who)
			await wait_physics_frames(AgentFinish.DATA.impact_frame - 1)
			var model: AgentModel = (agent.get_node("Model") as AgentLook).model()
			var line: Vector3 = model.barrel()
			var to: Vector3 = agent.finish.point() - model.muzzle_position()
			assert_almost_eq(agent.finish.point(), enemy.middle(), Vector3.ONE * 0.05, who)
			assert_gt(to.dot(line), 0.0, who + ": a boca do cano fica fora do corpo")
			assert_lt((to - line * to.dot(line)).length(), 0.12, who)
			# O Brutamontes deitado é mais alto que a arma.
			if path != "enemy_brute":
				assert_lt(line.y, -0.05, who + ": de cima para baixo")
			agent.queue_free()
			enemy.queue_free()
			await wait_physics_frames(2)
