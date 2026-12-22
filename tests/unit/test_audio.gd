extends GutTest
## Todo som pedido no código existe, e a música sobe e desce com a luta.


func test_todo_som_pedido_existe() -> void:
	var finder: RegEx = RegEx.create_from_string(
		'Sfx\\.(?:dress|once)\\([^&]{0,60}&"([a-z_]+)"(?: if .*? else &"([a-z_]+)")?'
	)
	var asked: Dictionary[StringName, bool] = {
		&"warn_pounce": true, &"warn_lunge": true, &"pistol": true, &"rifle": true, &"sniper": true
	}
	for folder: String in ["agents", "enemies", "heroes", "levels", "ui", "systems"]:
		_scan("res://" + folder, finder, asked)
	assert_gt(asked.size(), 20)
	for sound: StringName in asked:
		var stream: AudioStream = Sfx.stream(sound)
		if stream is AudioStreamRandomizer:
			assert_gt((stream as AudioStreamRandomizer).streams_count, 0, sound)
		else:
			assert_not_null(stream, sound)


func _scan(folder: String, finder: RegEx, asked: Dictionary[StringName, bool]) -> void:
	for sub: String in DirAccess.get_directories_at(folder):
		_scan(folder.path_join(sub), finder, asked)
	for file: String in DirAccess.get_files_at(folder):
		if not file.ends_with(".gd"):
			continue
		for found: RegExMatch in finder.search_all(
			FileAccess.get_file_as_string(folder.path_join(file))
		):
			asked[StringName(found.get_string(1))] = true
			if found.get_string(2):
				asked[StringName(found.get_string(2))] = true


func test_canais_existem_e_avisos_tem_o_seu() -> void:
	for bus: StringName in [&"Music", &"Ambience", &"Effects", &"Alerts"]:
		assert_gt(AudioServer.get_bus_index(bus), 0, bus)
	assert_true(Sfx.is_alert(&"warn_slam"))
	assert_false(Sfx.is_alert(&"coin"))


func test_musica_em_camadas_do_mesmo_tamanho() -> void:
	var first: float = Score.looping(Score.LAYERS[0]).get_length()
	for path: String in Score.LAYERS:
		assert_almost_eq(Score.looping(path).get_length(), first, 0.001)
	assert_eq(Score.goal(1, Score.Mood.EXPLORE), Score.SILENT)
	assert_eq(Score.goal(1, Score.Mood.FIGHT), 0.0)
	assert_eq(Score.goal(2, Score.Mood.FIGHT), Score.SILENT)
	assert_eq(Score.goal(2, Score.Mood.FINAL), 0.0)
