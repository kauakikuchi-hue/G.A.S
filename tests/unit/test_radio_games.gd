extends GutTest
## Os seis jogos do rádio: cada um dá para acertar, dá para errar, e o tempo esgotado é erro.

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _pilot: Pilot


func before_each() -> void:
	_rng.seed = 11
	_pilot = Pilot.new()


func _games() -> Array[RadioGame]:
	return [
		TuneGame.new(),
		CodeGame.new(),
		WireGame.new(),
		PulseGame.new(),
		SwitchGame.new(),
		AntennaGame.new()
	]


## Um quadro com a mão solta.
func _rest(game: RadioGame, move: Vector2 = Vector2.ZERO) -> int:
	var frame: PilotFrame = PilotFrame.new()
	frame.move = move
	_pilot.feed(frame)
	return game.step(_pilot)


## Aperta e solta.
func _tap(game: RadioGame, action: StringName) -> int:
	var frame: PilotFrame = PilotFrame.new()
	frame.bits = _pilot._bit(action)
	_pilot.feed(frame)
	var end: int = game.step(_pilot)
	return end if end != RadioGame.RUNNING else _rest(game)


func test_parado_o_tempo_acaba_e_e_erro() -> void:
	for game: RadioGame in _games():
		game.begin(_rng)
		var end: int = RadioGame.RUNNING
		var frames: int = 0
		while end == RadioGame.RUNNING and frames < 2000:
			end = _rest(game)
			frames += 1
		assert_eq(end, RadioGame.MISS, game.title)
		assert_lte(frames, 720, "%s: rodada curta" % game.title)
		assert_ne(game.hint, "")
		assert_false(game.keys.is_empty())


func test_sintonia() -> void:
	var game: TuneGame = TuneGame.new()
	for turn: int in 8:
		game.begin(_rng)
		assert_gt(absf(game.knob - game.goal), TuneGame.CLOSE, "nunca começa pronta")
		var end: int = RadioGame.RUNNING
		while end == RadioGame.RUNNING:
			var gap: float = game.goal - game.knob
			end = _rest(game, Vector2(signf(gap) if absf(gap) > 0.012 else 0.0, 0.0))
		assert_eq(end, RadioGame.HIT)


func test_codigo() -> void:
	var game: CodeGame = CodeGame.new()
	game.begin(_rng)
	var end: int = RadioGame.RUNNING
	for way: int in game.code.duplicate():
		end = _tap(game, CodeGame.WAYS[way])
	assert_eq(end, RadioGame.HIT)
	game.begin(_rng)
	assert_eq(_tap(game, CodeGame.WAYS[(game.code[0] + 1) % 4]), RadioGame.MISS)


func test_fios() -> void:
	var game: WireGame = WireGame.new()
	game.begin(_rng)
	var end: int = RadioGame.RUNNING
	var guard: int = 0
	while end == RadioGame.RUNNING and guard < 60:
		guard += 1
		var wanted: bool = game.right[game.row] == game.left[game.done]
		end = _tap(game, RadioGame.PRESS if wanted else RadioGame.DOWN)
	assert_eq(end, RadioGame.HIT)
	game.begin(_rng)
	while game.right[game.row] == game.left[game.done]:
		_tap(game, RadioGame.DOWN)
	assert_eq(_tap(game, RadioGame.PRESS), RadioGame.MISS)


func test_pulso() -> void:
	var game: PulseGame = PulseGame.new()
	game.begin(_rng)
	var end: int = RadioGame.RUNNING
	var guard: int = 0
	while end == RadioGame.RUNNING and guard < 1000:
		guard += 1
		var inside: bool = absf(game.needle - game.band) < PulseGame.BAND * 0.3
		end = _tap(game, RadioGame.PRESS) if inside else _rest(game)
	assert_eq(end, RadioGame.HIT)
	game.begin(_rng)
	_rest(game)
	while absf(game.needle - game.band) < PulseGame.BAND:
		_rest(game)
	assert_eq(_tap(game, RadioGame.PRESS), RadioGame.MISS)


func test_telefonista() -> void:
	var game: SwitchGame = SwitchGame.new()
	game.begin(_rng)
	var good: int = game.menu.find(SwitchGame.RIGHT_ONE)
	assert_between(good, 0, 4, "a emergência está sempre na lista")
	assert_eq(_tap(game, StringName("member_%d" % (good + 1))), RadioGame.HIT)
	game.begin(_rng)
	var bad: int = (game.menu.find(SwitchGame.RIGHT_ONE) + 1) % 5
	assert_eq(_tap(game, StringName("member_%d" % (bad + 1))), RadioGame.MISS)


func test_antena() -> void:
	var game: AntennaGame = AntennaGame.new()
	game.begin(_rng)
	var end: int = RadioGame.RUNNING
	while end == RadioGame.RUNNING:
		var gap: float = game.signal_at - game.mark
		end = _rest(game, Vector2(signf(gap) if absf(gap) > 0.02 else 0.0, 0.0))
	assert_eq(end, RadioGame.HIT)
