extends GutTest
## O que funciona no bar da base: memorial, brinde e dardos.

const BAR: PackedScene = preload("res://levels/base/rooms/bar.tscn")

var _old_path: String = TrophyBook.path


func before_each() -> void:
	TrophyBook.path = "user://test_bar.json"
	TrophyBook.clear()


func after_each() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TrophyBook.path))
	TrophyBook.path = _old_path
	TrophyBook.clear()


func _bar() -> Node3D:
	var room: Node3D = BAR.instantiate() as Node3D
	add_child_autofree(room)
	return room


func _tags(memorial: Memorial) -> int:
	var shown: int = 0
	for node: Node in memorial.get_children():
		if node.is_in_group(Memorial.TAGS) and not node.is_queued_for_deletion():
			shown += 1
	return shown


func test_uma_plaquinha_por_agente_enterrado() -> void:
	var memorial: Memorial = _bar().find_children("*", "Memorial", true, false)[0] as Memorial
	memorial.show_lost(3)
	assert_eq(_tags(memorial), 3)
	assert_string_contains(memorial.spot.note, "3")
	memorial.show_lost(0)
	assert_eq(_tags(memorial), 0)
	assert_eq(memorial.spot.note, "", "sem morto nao ha conta")
	memorial.show_lost(500)
	assert_eq(_tags(memorial), Memorial.HOOKS, "gancho nao se repete")
	assert_string_contains(memorial.spot.note, "500", "a conta continua certa")


func test_dardo_no_meio_vale_mais_e_fora_nao_vale() -> void:
	assert_eq(Darts.points_at(Vector2.ZERO), 50)
	assert_eq(Darts.points_at(Vector2(0.5, 0.0)), 0)
	assert_eq(Darts.points_at(Vector2(0.0, 0.1)), 20, "a fatia de cima e a do 20")
	assert_eq(Darts.points_at(Vector2(0.0, 0.2)), 60, "o anel do meio vale o triplo")
	assert_eq(Darts.points_at(Vector2(0.0, 0.35)), 40, "o de fora, o dobro")
	assert_eq(Darts.points_at(Vector2(0.0, -0.1)), 3, "a fatia de baixo e a do 3")


func test_mira_do_dardo_depende_so_do_quadro() -> void:
	for frame: int in [0, 7, 90, 1234]:
		assert_eq(Darts.aim_at(frame), Darts.aim_at(frame))
		assert_lt(Darts.aim_at(frame).length(), 0.5)
	assert_ne(Darts.aim_at(0), Darts.aim_at(30))


func test_tres_dardos_fecham_a_conta_e_o_recorde_fica() -> void:
	var darts: Darts = _bar().find_children("*", "Darts", true, false)[0] as Darts
	for i: int in 3:
		darts.spot.used.emit(null)
		await wait_physics_frames(Darts.WAIT_FRAMES + 2)
	var total: int = darts.total()
	assert_eq(darts.thrown(), 3)
	assert_eq(TrophyBook.count(Darts.BEST), total)
	darts.spot.used.emit(null)
	assert_eq(darts.thrown(), 1, "o quarto dardo comeca outra partida")


func test_um_dardo_por_vez() -> void:
	var darts: Darts = _bar().find_children("*", "Darts", true, false)[0] as Darts
	darts.spot.used.emit(null)
	darts.spot.used.emit(null)
	assert_eq(darts.thrown(), 1)
