extends GutTest


func test_offset_tem_a_distancia_pedida() -> void:
	var offset: Vector3 = IsoCamera.compute_offset(35.0, 45.0, 20.0)
	assert_almost_eq(offset.length(), 20.0, 0.001)


func test_offset_tem_a_inclinacao_pedida() -> void:
	var offset: Vector3 = IsoCamera.compute_offset(35.0, 45.0, 20.0)
	var horizontal: float = Vector2(offset.x, offset.z).length()
	var pitch: float = rad_to_deg(atan2(offset.y, horizontal))
	assert_almost_eq(pitch, 35.0, 0.001)


func test_giro_de_45_graus_fica_na_diagonal_positiva() -> void:
	var offset: Vector3 = IsoCamera.compute_offset(35.0, 45.0, 20.0)
	assert_gt(offset.x, 0.0)
	assert_gt(offset.z, 0.0)
	assert_almost_eq(offset.x, offset.z, 0.001)


## Sem perspectiva, o Godot reparte a sombra do sol por todo o alcance da câmera: com o padrão de
## 4000 m ela virava um pontilhado em volta dos pés.
func test_enxerga_ate_o_chao_do_alto_da_tela_e_pouco_mais() -> void:
	var camera: IsoCamera = IsoCamera.new()
	camera.settings = load("res://data/camera_iso.tres")
	add_child_autofree(camera)
	_assert_reach(camera, "parada")
	assert_lt(camera.far, 45.0)
	var target: Node3D = add_child_autofree(Node3D.new())
	camera.follow(target)
	camera.vision = 1.4
	camera.pull_back = 2.4
	await wait_physics_frames(20)
	_assert_reach(camera, "abrindo")
	await wait_physics_frames(150)
	_assert_reach(camera, "aberta na queda do Meteoro")
	camera.focus_on(target)
	await wait_physics_frames(60)
	_assert_reach(camera, "de perto")


func _assert_reach(camera: IsoCamera, when: String) -> void:
	var top: Vector3 = camera.global_position + camera.global_basis.y * camera.size * 0.5
	var floor_at: float = top.y / camera.global_basis.z.y
	assert_between(camera.far, floor_at + 4.0, floor_at + 16.0, when)


func test_a_sombra_do_sol_e_uma_so() -> void:
	for map: String in ["bunker/bunker", "lobby/lobby", "test_room"]:
		var scene: Node = (load("res://levels/%s.tscn" % map) as PackedScene).instantiate()
		for node: Node in scene.find_children("*", "DirectionalLight3D", true, false):
			var sun: DirectionalLight3D = node as DirectionalLight3D
			if sun.shadow_enabled:
				assert_eq(sun.directional_shadow_mode, DirectionalLight3D.SHADOW_ORTHOGONAL, map)
		scene.free()
