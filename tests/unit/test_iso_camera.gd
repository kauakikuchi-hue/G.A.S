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
