extends GutTest
## Troféus: o que conta, quando desbloqueia e o que fica gravado.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")
const LONGEST_TITLE: int = 14

## Um arquivo por processo: os testes podem rodar em paralelo.
var _test_path: String = "user://trophies_test_%d.json" % OS.get_process_id()
var _real_path: String = TrophyBook.path


func before_each() -> void:
	TrophyBook.path = _test_path
	TrophyBook.clear()


func after_each() -> void:
	if FileAccess.file_exists(_test_path):
		DirAccess.remove_absolute(_test_path)
	TrophyBook.path = _real_path
	TrophyBook.clear()
	PathGrid.current = null


func _trophy(id: StringName) -> TrophyData:
	return TrophyBook.find(id)


func _write(text: String) -> void:
	var file: FileAccess = FileAccess.open(_test_path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_trofeu_sai_uma_vez_so_na_conta_certa() -> void:
	var digger: TrophyData = _trophy(&"digger")
	assert_eq(TrophyBook.add(digger.fact, digger.goal - 1), [] as Array[TrophyData])
	assert_false(TrophyBook.is_won(digger))
	assert_eq(TrophyBook.add(digger.fact), [digger] as Array[TrophyData])
	assert_true(TrophyBook.is_won(digger))
	assert_eq(TrophyBook.add(digger.fact), [] as Array[TrophyData], "não repete o aviso")


func test_progresso_para_na_meta() -> void:
	var digger: TrophyData = _trophy(&"digger")
	TrophyBook.add(digger.fact, 12)
	assert_eq(TrophyBook.progress(digger), 12)
	assert_eq(TrophyBook.progress_text(digger), "12/%d" % digger.goal)
	TrophyBook.add(digger.fact, 9999)
	assert_eq(TrophyBook.progress(digger), digger.goal)


func test_recorde_guarda_o_maior() -> void:
	TrophyBook.reach(TrophyBook.GRADE, 3)
	TrophyBook.reach(TrophyBook.GRADE, 2)
	assert_eq(TrophyBook.count(TrophyBook.GRADE), 3, "cair de grau não desconta")
	assert_eq(TrophyBook.reach(TrophyBook.GRADE, 6), [_trophy(&"alpha")] as Array[TrophyData])


func test_volta_igual_depois_de_fechar_o_jogo() -> void:
	var digger: TrophyData = _trophy(&"digger")
	TrophyBook.add(digger.fact, digger.goal + 3)
	TrophyBook.add(TrophyBook.FLOORS, 4)
	TrophyBook.save()
	TrophyBook.clear()
	assert_eq(TrophyBook.count(TrophyBook.FLOORS), 4)
	assert_eq(TrophyBook.count(digger.fact), digger.goal + 3)
	assert_true(TrophyBook.is_won(digger))


func test_trofeu_ganho_nao_volta_atras_se_a_meta_crescer() -> void:
	var digger: TrophyData = _trophy(&"digger")
	var goal: int = digger.goal
	TrophyBook.add(digger.fact, goal)
	TrophyBook.save()
	TrophyBook.clear()
	digger.goal = goal * 10
	assert_true(TrophyBook.is_won(digger))
	digger.goal = goal


func test_arquivo_estragado_vale_como_nenhum() -> void:
	for text: String in [
		"",
		"{",
		"[1]",
		'{"version": 9, "counts": {"finished": 80}}',
		'{"version": 1, "counts": 5, "won": "tudo"}',
		'{"version": 1, "counts": {"finished": "muitas"}, "won": [7, "nada"]}',
	]:
		_write(text)
		TrophyBook.clear()
		assert_eq(TrophyBook.count(&"finished"), 0, text)
		for trophy: TrophyData in TrophyBook.all():
			assert_false(TrophyBook.is_won(trophy), text)


func test_conta_negativa_ou_enorme_no_arquivo_nao_quebra() -> void:
	_write('{"version": 1, "counts": {"finished": -40, "floors": 1e30}, "won": []}')
	TrophyBook.clear()
	assert_eq(TrophyBook.count(&"finished"), 0)
	assert_eq(TrophyBook.count(&"floors"), TrophyBook.MOST)


func test_nova_carreira_nao_apaga_trofeu() -> void:
	var real_run: String = RunSave.path
	RunSave.path = "user://trophies_run_%d.json" % OS.get_process_id()
	TrophyBook.add(TrophyBook.MISSIONS)
	TrophyBook.save()
	Session.clear()
	RunSave.erase()
	TrophyBook.clear()
	RunSave.path = real_run
	assert_true(TrophyBook.is_won(_trophy(&"first")))


func test_cada_trofeu_tem_nome_curto_conta_e_corpo() -> void:
	var ids: Array[StringName] = []
	var places: Array[int] = []
	for trophy: TrophyData in TrophyBook.all():
		assert_false(trophy.id in ids, "id repetido: %s" % trophy.id)
		assert_false(trophy.place in places, "lugar repetido: %d" % trophy.place)
		ids.append(trophy.id)
		places.append(trophy.place)
		assert_between(trophy.title.length(), 1, LONGEST_TITLE, trophy.title)
		assert_false(trophy.deed.is_empty(), "%s não diz o que conta" % trophy.id)
		assert_gt(trophy.goal, 0, trophy.title)
		assert_true(TrophyBook.knows(trophy.fact), "ninguém conta %s" % trophy.fact)
		var rig: Node3D = (load(trophy.body) as PackedScene).instantiate() as Node3D
		var acting: AnimationPlayer = rig.find_children("*", "AnimationPlayer", true, false)[0]
		assert_true(acting.has_animation(trophy.pose), "%s sem a pose" % trophy.id)
		rig.free()
	assert_gt(ids.size(), 9)


func _mission() -> BunkerDirector:
	seed(7)
	var room: Node = BUNKER.instantiate()
	(room.get_node("Player") as AgentCube).is_player = false
	var director: BunkerDirector = room.get_node("Director")
	director.rng.seed = 7
	add_child_autofree(room)
	return director


func _watch(director: BunkerDirector) -> TrophyWatch:
	var watch: TrophyWatch = TrophyWatch.new()
	add_child_autofree(watch)
	watch.follow(director)
	return watch


func _corpse(kind: String) -> EnemyCube:
	var enemy: EnemyCube = (
		(load("res://enemies/enemy_%s.tscn" % kind) as PackedScene).instantiate() as EnemyCube
	)
	add_child_autofree(enemy)
	return enemy


func test_finalizar_conta_no_geral_e_no_tipo() -> void:
	var director: BunkerDirector = _mission()
	_watch(director)
	director.squad.player.finish.landed.emit(_corpse("brute"))
	director.squad.members[2].finish.landed.emit(_corpse("devourer"))
	assert_eq(TrophyBook.count(TrophyBook.FINISHED), 2)
	assert_eq(TrophyBook.count(&"finished_brute"), 1)
	assert_eq(TrophyBook.count(&"finished_devourer"), 1)


func test_descer_um_andar_conta_o_que_ficou_para_tras() -> void:
	var director: BunkerDirector = _mission()
	_watch(director)
	assert_eq(TrophyBook.count(TrophyBook.FLOORS), 0)
	director.start_floor(1)
	assert_eq(TrophyBook.count(TrophyBook.FLOORS), 1)
	director.start_floor(2)
	assert_eq(TrophyBook.count(TrophyBook.FLOORS), 2)


func test_vencer_conta_missao_andar_vilao_e_ninguem_caido() -> void:
	var director: BunkerDirector = _mission()
	director.start_floor(2)
	director.map.open_room(director.plan.exit)
	var watch: TrophyWatch = _watch(director)
	director.won = true
	director.stage = BunkerDirector.Stage.LEAVING
	watch.look()
	watch.look()
	assert_eq(TrophyBook.count(TrophyBook.MISSIONS), 1, "uma missão conta uma vez")
	assert_eq(TrophyBook.count(TrophyBook.FLOORS), 1)
	assert_eq(TrophyBook.count(&"beat_villain"), 1)
	assert_eq(TrophyBook.count(TrophyBook.CLEAN), 1)
	assert_true(FileAccess.file_exists(_test_path), "fim de missão grava")


func test_queda_na_missao_tira_so_o_trofeu_de_ninguem_caido() -> void:
	var director: BunkerDirector = _mission()
	var watch: TrophyWatch = _watch(director)
	director.squad.falls = 1
	director.won = true
	director.stage = BunkerDirector.Stage.LEAVING
	watch.look()
	assert_eq(TrophyBook.count(TrophyBook.MISSIONS), 1)
	assert_eq(TrophyBook.count(TrophyBook.CLEAN), 0)


func test_perder_nao_conta_missao() -> void:
	var director: BunkerDirector = _mission()
	var watch: TrophyWatch = _watch(director)
	director.won = false
	director.stage = BunkerDirector.Stage.LEAVING
	watch.look()
	assert_eq(TrophyBook.count(TrophyBook.MISSIONS), 0)
	assert_eq(TrophyBook.count(TrophyBook.FLOORS), 0)


func test_grau_da_placa_vira_recorde() -> void:
	assert_eq(TrophyWatch.rank_of("3F"), 1)
	assert_eq(TrophyWatch.rank_of("1A"), 6)
	assert_eq(TrophyWatch.rank_of(""), 0)


func test_aviso_mostra_um_trofeu_de_cada_vez() -> void:
	var notice: TrophyNotice = TrophyNotice.new()
	add_child_autofree(notice)
	notice.show_all([_trophy(&"first"), _trophy(&"digger")])
	assert_eq(notice.text(), _trophy(&"first").title)
	notice.skip()
	assert_eq(notice.text(), _trophy(&"digger").title)
	notice.skip()
	assert_eq(notice.text(), "", "sem nada para dizer, some")


func test_aviso_para_encostado_na_direita_da_tela() -> void:
	var notice: TrophyNotice = TrophyNotice.new()
	add_child_autofree(notice)
	notice.show_all([_trophy(&"feast"), _trophy(&"alpha")])
	for i: int in 2:
		await wait_seconds(TrophyNotice.SLIDE + 0.15)
		var box: Rect2 = notice.box()
		assert_almost_eq(
			box.end.x, get_viewport().get_visible_rect().size.x, 1.0, "encosta na beirada"
		)
		assert_almost_eq(box.position.y, TrophyNotice.TOP, 1.0, "embaixo do dinheiro")
		assert_between(box.size.x, 100.0, 400.0, "do tamanho do que diz")
		notice.skip()
