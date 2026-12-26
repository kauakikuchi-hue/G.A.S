extends GutTest
## O sorteio dos acontecimentos da base: semente, intervalo, chance, descanso e limite.


func _event(id: StringName, every: float, chance: float, rest: float = 0.0) -> BaseEventData:
	var data: BaseEventData = BaseEventData.new()
	data.id = id
	data.draw_every_seconds = every
	data.chance_percent = chance
	data.rest_seconds = rest
	return data


func _rules(limit: int = 9, quiet: float = 0.0) -> BaseRoutineData:
	var rules: BaseRoutineData = BaseRoutineData.new()
	rules.max_at_once = limit
	rules.quiet_seconds_on_arrival = quiet
	return rules


func _draw(events: Array[BaseEventData], rules: BaseRoutineData, number: int = 5) -> EventDraw:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = number
	return EventDraw.new(events, rules, rng)


## Os quadros em que cada um ganhou. Todo acontecimento acaba na hora.
func _wins(draw: EventDraw, ticks: int) -> Array[String]:
	var found: Array[String] = []
	for tick: int in range(1, ticks + 1):
		for data: BaseEventData in draw.draw(tick):
			found.append("%s %d" % [data.id, tick])
			draw.began(data.id)
			draw.ended(data, tick)
	return found


func test_mesma_semente_mesma_lista() -> void:
	var events: Array[BaseEventData] = [_event(&"a", 5.0, 40.0), _event(&"b", 7.0, 30.0)]
	var one: Array[String] = _wins(_draw(events, _rules()), 36000)
	assert_eq(one, _wins(_draw(events, _rules()), 36000))
	assert_ne(one, _wins(_draw(events, _rules(), 6), 36000), "outra semente, outra lista")
	assert_gt(one.size(), 20)


func test_so_sorteia_no_intervalo() -> void:
	var found: Array[String] = _wins(_draw([_event(&"a", 10.0, 100.0)], _rules(9, 8.0)), 3000)
	assert_eq(found, ["a 1080", "a 1680", "a 2280", "a 2880"] as Array[String])


func test_chance_vale_o_que_diz() -> void:
	var draw: EventDraw = _draw([_event(&"a", 5.0, 20.0)], _rules())
	var count: int = _wins(draw, 5 * 60 * 6000).size()
	assert_almost_eq(count / 6000.0, 0.2, 0.02)
	assert_eq(_wins(_draw([_event(&"a", 5.0, 0.0)], _rules()), 36000).size(), 0)


func test_descansa_antes_de_repetir() -> void:
	var found: Array[String] = _wins(_draw([_event(&"a", 5.0, 100.0, 12.0)], _rules()), 3000)
	assert_eq(found, ["a 300", "a 1200", "a 2100", "a 3000"] as Array[String])


func test_nao_passa_do_limite_nem_repete_o_que_corre() -> void:
	var events: Array[BaseEventData] = [
		_event(&"a", 5.0, 100.0), _event(&"b", 5.0, 100.0), _event(&"c", 5.0, 100.0)
	]
	var draw: EventDraw = _draw(events, _rules(2))
	var won: Array[BaseEventData] = draw.draw(300)
	assert_eq(won.size(), 2)
	for data: BaseEventData in won:
		draw.began(data.id)
	assert_eq(draw.draw(600).size(), 0, "dois correndo: não cabe mais")
	draw.ended(won[0], 600)
	assert_eq(draw.draw(900).size(), 1)


func test_desligado_nunca_acontece() -> void:
	var off: BaseEventData = _event(&"a", 5.0, 100.0)
	off.is_on = false
	assert_eq(_wins(_draw([off], _rules()), 6000).size(), 0)


func test_cada_arquivo_tem_roteiro() -> void:
	var seen: Array[StringName] = []
	for data: BaseEventData in BaseEventData.load_all():
		assert_true(BaseRoutine.SCRIPTS.has(data.id), data.id)
		assert_ne(data.what_happens, "", data.id)
		seen.append(data.id)
	assert_eq(seen.size(), BaseRoutine.SCRIPTS.size())
	for id: StringName in [&"vomit", &"leave", &"fight"]:
		assert_true(id in seen, "%s foi pedido pelo dono" % id)
