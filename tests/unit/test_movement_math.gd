extends GutTest

const YAW: float = 45.0
const S: float = 0.70710678


func test_cima_na_tela_afasta_da_camera() -> void:
	var dir: Vector3 = MovementMath.input_to_world(Vector2(0, -1), YAW)
	assert_almost_eq(dir, Vector3(-S, 0, -S), Vector3.ONE * 0.001)


func test_direita_na_tela_vai_para_direita_da_camera() -> void:
	var dir: Vector3 = MovementMath.input_to_world(Vector2(1, 0), YAW)
	assert_almost_eq(dir, Vector3(S, 0, -S), Vector3.ONE * 0.001)


func test_diagonal_nao_passa_de_velocidade_cheia() -> void:
	var dir: Vector3 = MovementMath.input_to_world(Vector2(1, 1), YAW)
	assert_almost_eq(dir.length(), 1.0, 0.001)


func test_sem_entrada_fica_parado() -> void:
	assert_eq(MovementMath.input_to_world(Vector2.ZERO, YAW), Vector3.ZERO)


func test_acelera_sem_passar_do_alvo() -> void:
	var v: Vector3 = MovementMath.step_velocity(Vector3.ZERO, Vector3(5, 0, 0), 40.0, 50.0, 1.0)
	assert_almost_eq(v, Vector3(5, 0, 0), Vector3.ONE * 0.001)


func test_acelera_aos_poucos() -> void:
	var v: Vector3 = MovementMath.step_velocity(Vector3.ZERO, Vector3(5, 0, 0), 40.0, 50.0, 0.05)
	assert_almost_eq(v.x, 2.0, 0.001)


func test_preserva_velocidade_vertical() -> void:
	var v: Vector3 = MovementMath.step_velocity(Vector3(0, -3, 0), Vector3.ZERO, 40.0, 50.0, 0.1)
	assert_eq(v.y, -3.0)


func test_mapa_de_acoes_tem_teclado_e_controle() -> void:
	for action: String in ["move_left", "move_right", "move_up", "move_down"]:
		assert_true(InputMap.has_action(action), action)
		var kinds: Array[String] = []
		for ev: InputEvent in InputMap.action_get_events(action):
			kinds.append(ev.get_class())
		assert_has(kinds, "InputEventKey", action)
		assert_has(kinds, "InputEventJoypadMotion", action)


func test_espremido_no_nivel_do_chao_nao_acumula_queda() -> void:
	var body: CharacterBody3D = CharacterBody3D.new()
	add_child_autofree(body)
	body.velocity.y = -5.0
	assert_eq(MovementMath.fall(body, 9.8, 0.1), 0.0)
	body.global_position.y = 1.0
	assert_almost_eq(MovementMath.fall(body, 9.8, 0.1), -5.98, 0.001)
