extends GutTest

var _light: AttackData = load("res://data/attack_light.tres")


func test_tempos_do_golpe_em_ordem() -> void:
	var d: AttackData = _light
	assert_eq(AttackTimeline.phase_at(d, -1), AttackTimeline.Phase.IDLE)
	assert_eq(AttackTimeline.phase_at(d, 0), AttackTimeline.Phase.STARTUP)
	assert_eq(AttackTimeline.phase_at(d, d.startup_frames), AttackTimeline.Phase.ACTIVE)
	var rec: int = d.startup_frames + d.active_frames
	assert_eq(AttackTimeline.phase_at(d, rec), AttackTimeline.Phase.RECOVERY)
	var total: int = AttackTimeline.total_frames(d)
	assert_eq(AttackTimeline.phase_at(d, total), AttackTimeline.Phase.IDLE)


func test_so_cancela_depois_do_ativo() -> void:
	var d: AttackData = _light
	var first_cancel: int = d.startup_frames + d.active_frames + d.cancel_after_frames
	assert_false(AttackTimeline.can_cancel(d, 0))
	assert_false(AttackTimeline.can_cancel(d, d.startup_frames))
	assert_false(AttackTimeline.can_cancel(d, first_cancel - 1))
	assert_true(AttackTimeline.can_cancel(d, first_cancel))


func test_numbers_do_golpe_leve_dentro_da_aba_qualidade() -> void:
	var d: AttackData = _light
	assert_between(d.hitstop_frames, 2, 4, "hitstop leve: 2 a 4 quadros")
	assert_lt(d.hitstop_frames, 20, "acima de 20 parece bug")
	assert_lt(d.startup_frames, 8, "preparação do jogador é curta")
	var shake_seconds: float = d.shake_trauma / 1.8
	assert_between(shake_seconds, 0.1, 0.3, "tremor de 0,1 a 0,3 s")


func test_golpe_pesado_dentro_da_aba_qualidade() -> void:
	var heavy: AttackData = load("res://data/attack_heavy.tres")
	assert_between(heavy.hitstop_frames, 6, 10, "hitstop pesado: 6 a 10 quadros")
	assert_between(heavy.shake_trauma / 1.8, 0.1, 0.3)
	assert_true(heavy.staggers)


func test_faixa_acerta_dentro_e_erra_fora() -> void:
	var o: Vector3 = Vector3.ZERO
	var f: Vector3 = Vector3.FORWARD
	assert_true(AttackMath.in_lane(o, f, Vector3(0.6, 0, -7), 8.0, 1.5))
	assert_false(AttackMath.in_lane(o, f, Vector3(0.9, 0, -4), 8.0, 1.5))
	assert_false(AttackMath.in_lane(o, f, Vector3(0, 0, -8.5), 8.0, 1.5))
	assert_false(AttackMath.in_lane(o, f, Vector3(0, 0, 1), 8.0, 1.5))


func test_alcance_frente_sim_costas_nao() -> void:
	var o: Vector3 = Vector3.ZERO
	var f: Vector3 = Vector3.FORWARD
	assert_true(AttackMath.in_arc(o, f, Vector3(0, 0, -1.2), 1.6, 110.0))
	assert_false(AttackMath.in_arc(o, f, Vector3(0, 0, 1.2), 1.6, 110.0))
	assert_false(AttackMath.in_arc(o, f, Vector3(0, 0, -2.0), 1.6, 110.0))
	assert_true(AttackMath.in_arc(o, f, Vector3(0.8, 0, -1.0), 1.6, 110.0))
	assert_false(AttackMath.in_arc(o, f, Vector3(1.2, 0, -0.2), 1.6, 110.0))


func test_golpe_em_circulo_acerta_todos_os_lados() -> void:
	for i: int in 16:
		var pos: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
		assert_true(AttackMath.in_arc(Vector3.ZERO, Vector3.FORWARD, pos, 1.5, 360.0))


func test_hitstop_congela_e_solta() -> void:
	var clock: HitstopClock = HitstopClock.new()
	clock.add_frames(3)
	assert_true(clock.tick())
	assert_true(clock.tick())
	assert_true(clock.tick())
	assert_false(clock.tick())


func test_hitstop_nao_soma_fica_com_o_maior() -> void:
	var clock: HitstopClock = HitstopClock.new()
	clock.add_frames(8)
	clock.add_frames(3)
	var frozen: int = 0
	while clock.tick():
		frozen += 1
	assert_eq(frozen, 8)


func test_hitstop_nao_mexe_no_tempo_do_jogo() -> void:
	var clock: HitstopClock = HitstopClock.new()
	clock.add_frames(10)
	assert_eq(Engine.time_scale, 1.0)


func test_tremor_cresce_ao_quadrado_e_some() -> void:
	assert_almost_eq(IsoCamera.shake_amount(0.5), 0.25, 0.0001)
	assert_eq(IsoCamera.shake_amount(2.0), 1.0)
	assert_eq(IsoCamera.decay_trauma(0.1, 1.8, 0.1), 0.0)
