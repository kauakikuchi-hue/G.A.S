extends GutTest
## O peso do corpo: pende para onde acelera, volta ao prumo e nunca passa do limite.


func _run(sway: BodySway, velocity: Vector3, frames: int) -> void:
	for i: int in frames:
		sway.step(velocity)


func test_pende_para_onde_arranca_e_volta() -> void:
	var sway: BodySway = BodySway.new()
	_run(sway, Vector3(6.0, 0.0, 0.0), 8)
	assert_gt(sway.amount().x, 0.08)
	assert_almost_eq(sway.amount().y, 0.0, 0.001)
	_run(sway, Vector3(6.0, 0.0, 0.0), 120)
	assert_almost_eq(sway.amount().length(), 0.0, 0.01, "em velocidade firme, fica em pé")


func test_freia_pendendo_para_tras() -> void:
	var sway: BodySway = BodySway.new()
	_run(sway, Vector3(6.0, 0.0, 0.0), 120)
	_run(sway, Vector3.ZERO, 8)
	assert_lt(sway.amount().x, -0.08)


func test_o_tranco_vai_na_direcao_do_golpe_e_tem_limite() -> void:
	var sway: BodySway = BodySway.new()
	sway.kick(Vector3(0.0, 0.0, -1.0), 0.09)
	_run(sway, Vector3.ZERO, 3)
	assert_lt(sway.amount().y, -0.05)
	for i: int in 30:
		sway.kick(Vector3.RIGHT, 1.0)
		sway.step(Vector3.ZERO)
		assert_true(sway.amount().length() <= BodySway.LIMIT + 0.001)


func test_corpo_pesado_quase_nao_se_mexe() -> void:
	var light: BodySway = BodySway.new(1.0)
	var heavy: BodySway = BodySway.new(0.3)
	for sway: BodySway in [light, heavy]:
		sway.kick(Vector3.RIGHT, 0.09)
		_run(sway, Vector3.ZERO, 3)
	assert_lt(heavy.amount().x, light.amount().x * 0.5)


func test_o_alto_do_corpo_vai_para_o_lado_certo() -> void:
	var sway: BodySway = BodySway.new()
	sway.kick(Vector3.RIGHT, 0.09)
	_run(sway, Vector3.ZERO, 3)
	for yaw: float in [0.0, 1.0, PI, -2.0]:
		var facing: Basis = Basis(Vector3.UP, yaw)
		var top: Vector3 = facing * sway.body(facing) * Vector3.UP
		assert_gt(top.x, 0.05, "virado %.1f" % yaw)
		assert_almost_eq(top.z, 0.0, 0.001)
