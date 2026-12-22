extends GutTest


func test_anel_do_jogador_difere_dos_outros() -> void:
	var s: MarkerSettings = MarkerSettings.new()
	var player: Dictionary = AgentMarker.ring_style(s, true)
	var ally: Dictionary = AgentMarker.ring_style(s, false)
	assert_ne(player["color"], ally["color"])
	assert_gt(float(player["width"]), float(ally["width"]))


func test_jogador_tem_seta_e_aliado_nao() -> void:
	var player: AgentMarker = AgentMarker.new()
	add_child_autofree(player)
	player.setup(true, "1A")
	var ally: AgentMarker = AgentMarker.new()
	add_child_autofree(ally)
	ally.setup(false, "2B")
	await wait_physics_frames(1)
	assert_not_null(player.get_node_or_null("Arrow"))
	assert_null(ally.get_node_or_null("Arrow"))
	assert_not_null(ally.get_node_or_null("Ring"))
	assert_eq((ally.get_node("Tag") as Label3D).text, "2B")


func test_cores_do_marcador_fogem_do_codigo_de_efeitos() -> void:
	var s: MarkerSettings = load("res://data/agent_markers.tres")
	var reserved: Array[float] = [0.0, 0.78, 0.55, 0.15]  # vermelho, roxo, azul-gelo, amarelo
	for c: Color in [s.player_color, s.ally_color]:
		if c.s < 0.2:
			continue  # quase branco não compete com nenhuma cor de efeito
		for hue: float in reserved:
			var dist: float = absf(c.h - hue)
			dist = minf(dist, 1.0 - dist)
			assert_gt(dist, 0.06, "cor %s perto de matiz reservado %s" % [c, hue])
