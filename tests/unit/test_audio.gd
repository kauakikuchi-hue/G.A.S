extends GutTest
## Todo som pedido no código existe, a interface não grita e a música sobe e desce com a luta.

## O tiro do jogador, no volume em que ele toca.
const PISTOL_DB: float = -7.0
## O maior volume pedido no código para cada som de interface.
const UI_DB: Dictionary[StringName, float] = {
	&"ui_move": -12.0,
	&"ui_ok": -8.0,
	&"ui_back": -8.0,
	&"buy": -5.0,
	&"order": -6.0,
	&"click": 0.0,
	&"code_ok": -5.0,
	&"code_bad": -10.0,
}
const RATE: float = 44100.0
const WINDOW: int = 2205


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


func test_interface_tem_canal_proprio() -> void:
	assert_gt(AudioServer.get_bus_index(&"Interface"), 0)
	for sound: StringName in UI_DB:
		assert_true(Sfx.is_interface(sound), sound)
	for sound: StringName in [&"door", &"pistol", &"coin", &"warn_slam"]:
		assert_false(Sfx.is_interface(sound), sound)
	var player: AudioStreamPlayer = autofree(AudioStreamPlayer.new())
	Sfx.dress(player, &"ui_ok")
	assert_eq(player.bus, &"Interface")


## O dono reclamou que os cliques doíam: nenhum passa do tiro da pistola dele, e quase nada
## toca na faixa aguda.
func test_interface_nao_passa_do_tiro_nem_apita() -> void:
	var shot: float = _loudest(_samples(&"pistol")) + PISTOL_DB
	for sound: StringName in UI_DB:
		var wave: PackedFloat32Array = _samples(sound)
		assert_lt(_loudest(wave) + UI_DB[sound], shot, sound)
		assert_lt(_sharp_share(wave), 0.1, sound)


func _samples(sound: StringName) -> PackedFloat32Array:
	var stream: AudioStream = Sfx.stream(sound)
	if stream is AudioStreamRandomizer:
		stream = (stream as AudioStreamRandomizer).get_stream(0)
	var playback: AudioStreamPlayback = stream.instantiate_playback()
	playback.start()
	var wave: PackedFloat32Array = PackedFloat32Array()
	for pair: Vector2 in playback.mix_audio(1.0, int(stream.get_length() * RATE)):
		wave.append((pair.x + pair.y) * 0.5)
	return wave


## A janela de 50 ms mais forte, em dB.
func _loudest(wave: PackedFloat32Array) -> float:
	var best: float = 0.0
	for start: int in range(0, wave.size(), WINDOW / 2):
		var sum: float = 0.0
		for i: int in range(start, mini(start + WINDOW, wave.size())):
			sum += wave[i] * wave[i]
		best = maxf(best, sum / WINDOW)
	return linear_to_db(sqrt(best))


## Quanto da energia fica acima de 2 kHz (dois filtros de um polo em série).
func _sharp_share(wave: PackedFloat32Array) -> float:
	var keep: float = exp(-TAU * 2000.0 / RATE)
	var low: Vector2 = Vector2.ZERO
	var high: Vector2 = Vector2.ZERO
	var all: float = 0.0
	var sharp: float = 0.0
	for value: float in wave:
		low.x = value + (low.x - value) * keep
		high.x = value - low.x
		low.y = high.x + (low.y - high.x) * keep
		high.y = high.x - low.y
		all += value * value
		sharp += high.y * high.y
	return sharp / maxf(all, 0.000001)


func test_musica_em_camadas_do_mesmo_tamanho() -> void:
	var first: float = Score.looping(Score.LAYERS[0]).get_length()
	for path: String in Score.LAYERS:
		assert_almost_eq(Score.looping(path).get_length(), first, 0.001)
	assert_eq(Score.goal(1, Score.Mood.EXPLORE), Score.SILENT)
	assert_eq(Score.goal(1, Score.Mood.FIGHT), 0.0)
	assert_eq(Score.goal(2, Score.Mood.FIGHT), Score.SILENT)
	assert_eq(Score.goal(2, Score.Mood.FINAL), 0.0)
