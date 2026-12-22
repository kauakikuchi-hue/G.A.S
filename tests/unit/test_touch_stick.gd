extends GutTest

var _stick: TouchStick


func before_each() -> void:
	_stick = TouchStick.new()
	add_child_autofree(_stick)


func after_each() -> void:
	for action: String in StickMath.ACTIONS:
		Input.action_release(action)


## Ponto na metade esquerda (a tela sem janela tem só 64 px).
func _left() -> Vector2:
	return _stick.get_viewport_rect().size * Vector2(0.1, 0.5)


func _touch(pos: Vector2, pressed: bool, index: int = 0) -> void:
	var ev: InputEventScreenTouch = InputEventScreenTouch.new()
	ev.index = index
	ev.position = pos
	ev.pressed = pressed
	_stick._input(ev)


func _drag(pos: Vector2, index: int = 0) -> void:
	var ev: InputEventScreenDrag = InputEventScreenDrag.new()
	ev.index = index
	ev.position = pos
	_stick._input(ev)


func test_zona_morta_zera() -> void:
	var v: Vector2 = StickMath.vector_from_drag(Vector2.ZERO, Vector2(5, 0), 90.0, 0.15)
	assert_eq(v, Vector2.ZERO)


func test_arrastar_alem_do_raio_limita_em_um() -> void:
	var v: Vector2 = StickMath.vector_from_drag(Vector2.ZERO, Vector2(500, 0), 90.0, 0.15)
	assert_almost_eq(v.length(), 1.0, 0.001)


func test_forcas_por_direcao() -> void:
	var s: Dictionary = StickMath.action_strengths(Vector2(0.5, -1.0))
	assert_almost_eq(float(s["move_right"]), 0.5, 0.001)
	assert_almost_eq(float(s["move_up"]), 1.0, 0.001)
	assert_eq(float(s["move_left"]), 0.0)
	assert_eq(float(s["move_down"]), 0.0)


func test_toque_e_arraste_apertam_o_mesmo_mapa_do_teclado() -> void:
	_touch(_left(), true)
	_drag(_left() + Vector2(200, 0))
	var v: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	assert_gt(v.x, 0.9)


func test_soltar_o_dedo_para() -> void:
	_touch(_left(), true)
	_drag(_left() + Vector2(0, -200))
	_touch(_left() + Vector2(0, -200), false)
	var v: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	assert_eq(v, Vector2.ZERO)


func test_toque_na_metade_direita_nao_vira_stick() -> void:
	var right: Vector2 = _stick.get_viewport_rect().size * Vector2(0.9, 0.5)
	_touch(right, true)
	_drag(right + Vector2(200, 0))
	assert_eq(_stick.get_vector(), Vector2.ZERO)


func test_segundo_dedo_nao_rouba_o_stick() -> void:
	_touch(_left(), true, 0)
	_touch(_left(), true, 1)
	_drag(_left() + Vector2(0, -200), 1)
	assert_eq(_stick.get_vector(), Vector2.ZERO)
