extends GutTest
## Cada jeito de morrer toca até o fim, com e sem gore.


func test_every_death_runs_to_the_end() -> void:
	for style: int in KillCam.CLIPS:
		for calm: bool in [false, true]:
			var cam: KillCam = KillCam.new()
			cam.style = style as AttackData.Death
			cam.calm = calm
			add_child(cam)
			watch_signals(cam)
			for i: int in KillCam.FRAMES:
				cam._physics_process(1.0 / 60.0)
			assert_signal_emitted(cam, "finished")
	await get_tree().process_frame


func test_blows_know_their_death() -> void:
	var crush: AttackData = load("res://data/attack_enemy_crush.tres")
	var pistol: AttackData = load("res://data/attack_pistol.tres")
	assert_eq(crush.death, AttackData.Death.FLAT)
	assert_eq(pistol.death, AttackData.Death.FRIEND)


func _run(cam: KillCam) -> void:
	add_child(cam)
	watch_signals(cam)
	for i: int in KillCam.FRAMES:
		cam._physics_process(1.0 / 60.0)
	assert_signal_emitted(cam, "finished")


func test_quem_aparece_e_quem_morreu() -> void:
	for number: int in range(1, 6):
		var cam: KillCam = KillCam.new()
		cam.victim = number
		cam.tag = "%dF" % number
		_run(cam)
		assert_string_contains(cam._stage._verdict.text, cam.tag)
	await get_tree().process_frame


func test_toda_morte_tem_cena_laudo_e_hora_do_golpe() -> void:
	for style: int in AttackData.Death.values():
		if style == AttackData.Death.METEOR:
			assert_false(KillCam.has_scene(style), "a queda dele já é a cena")
			continue
		assert_true(KillCam.has_scene(style), "morte %d" % style)
		assert_true(KillCam.CARDS.has(style))
		assert_true(KillCam.IMPACT.has(style))


func test_a_pausa_do_golpe_nao_corta_a_piada() -> void:
	for style: int in KillCam.CLIPS:
		var cam: KillCam = KillCam.new()
		cam.style = style as AttackData.Death
		_run(cam)
		# A última piada começa no quadro 142 e precisa de um segundo na tela.
		assert_gt(cam._frame, 142 + 60, "morte %d" % style)
	await get_tree().process_frame


func test_no_golpe_a_cena_para() -> void:
	var cam: KillCam = KillCam.new()
	add_child_autofree(cam)
	while cam._hold == 0:
		cam._physics_process(1.0 / 60.0)
	var stopped_at: int = cam._frame
	for i: int in KillCam.HOLD:
		cam._physics_process(1.0 / 60.0)
	assert_eq(cam._frame, stopped_at)
	cam._physics_process(1.0 / 60.0)
	assert_gt(cam._frame, stopped_at)


## Depois do golpe: quantas tripas, manchas e pedaços do corpo a cena mostrou.
func _count_gore(style: int, calm: bool) -> Vector3i:
	var cam: KillCam = KillCam.new()
	cam.style = style as AttackData.Death
	cam.calm = calm
	add_child_autofree(cam)
	var most: Vector3i = Vector3i.ZERO
	while cam._age < KillCam.FRAMES - 1:
		cam._physics_process(1.0 / 60.0)
		most.x = maxi(most.x, cam._gore._guts.size())
		most.y = maxi(most.y, cam._gore._stains.size())
		most.z = maxi(most.z, cam._gore._lenses.size())
	return most


func test_menos_sangue_tira_tripas_e_manchas() -> void:
	for style: int in KillCam.CLIPS:
		assert_eq(_count_gore(style, true), Vector3i.ZERO, "morte %d" % style)


func test_quem_e_aberto_mostra_as_tripas() -> void:
	for style: int in [
		AttackData.Death.BITE,
		AttackData.Death.FLAT,
		AttackData.Death.HOLE,
		AttackData.Death.SWALLOW,
	]:
		var seen: Vector3i = _count_gore(style, false)
		assert_gt(seen.x, 0, "tripas na morte %d" % style)
		assert_gt(seen.y, 0, "sangue na morte %d" % style)


func test_as_tripas_caem_e_param_no_chao() -> void:
	var guts: KillGuts = KillGuts.make(16, Vector3(0.0, 1.0, 0.0), Vector3.ZERO, null)
	add_child_autofree(guts)
	for i: int in 240:
		guts.step()
	assert_almost_eq(guts.lowest(), KillGuts.FLOOR, 0.05)


func test_quem_morre_atua_a_cena_inteira() -> void:
	for style: int in KillCam.CLIPS:
		var cam: KillCam = KillCam.new()
		cam.style = style as AttackData.Death
		add_child_autofree(cam)
		var clip: StringName = KillVictim.LIBRARY + "/" + KillCam.CLIPS[style]
		assert_eq(cam._body._players[0].current_animation, clip, "morte %d" % style)
		# Antes do golpe ele já se mexe: preparo, não um boneco parado.
		var lowest: float = INF
		var highest: float = -INF
		while cam._frame < KillCam.IMPACT[style]:
			cam._physics_process(1.0 / 60.0)
			var high: float = cam._body.head().y
			lowest = minf(lowest, high)
			highest = maxf(highest, high)
		assert_gt(highest - lowest, 0.01, "morte %d" % style)


func test_o_corte_acompanha_a_pose() -> void:
	var cam: KillCam = KillCam.new()
	add_child_autofree(cam)
	var standing: float = cam._body.neck().y
	while cam._frame < 200:
		cam._physics_process(1.0 / 60.0)
	assert_lt(cam._body.neck().y, standing * 0.5, "caído, o pescoço está perto do chão")
	assert_almost_eq(cam._head.position.y, KillVictim.HEAD_ROUND, 0.02, "a cabeça para no chão")


func test_o_clarao_do_choque_respeita_o_limite() -> void:
	var cam: KillCam = KillCam.new()
	cam.style = AttackData.Death.ZAP
	add_child_autofree(cam)
	var turned_on: Array[int] = []
	var before: bool = false
	while cam._age < KillCam.FRAMES - 1:
		cam._physics_process(1.0 / 60.0)
		var lit: bool = cam._body._skins[0].get_shader_parameter("xray") == true
		if lit and not before:
			turned_on.append(cam._age)
		before = lit
	assert_gt(turned_on.size(), 1)
	for i: int in range(3, turned_on.size()):
		assert_gt(turned_on[i] - turned_on[i - 3], 60, "no máximo três clarões por segundo")


func test_o_engolido_some_na_boca() -> void:
	var cam: KillCam = KillCam.new()
	cam.style = AttackData.Death.SWALLOW
	add_child_autofree(cam)
	while cam._frame < 60:
		cam._physics_process(1.0 / 60.0)
	assert_true(cam._body.low.visible)
	while cam._frame < 120:
		cam._physics_process(1.0 / 60.0)
	assert_false(cam._body.low.visible)
