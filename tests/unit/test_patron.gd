extends GutTest
## O figurante do clube: só mexe osso quando aparece, e em passo largo quando o gesto é pequeno.

const TICK: float = 1.0 / 60.0


func _patron(activity: Patron.Activity, tag: String = "1A") -> Patron:
	var body: Patron = Patron.new()
	body.activity = activity
	body.tag = tag
	body.solid = false
	add_child_autofree(body)
	# Aqui quem conta o tempo é o teste.
	body.set_process(false)
	return body


func _at(body: Patron) -> float:
	return body._player.current_animation_position


## Em quantos destes quadros a pose mudou.
func _moves(body: Patron, ticks: int) -> int:
	var moved: int = 0
	for n: int in ticks:
		var before: float = _at(body)
		body._process(TICK)
		moved += int(not is_equal_approx(before, _at(body)))
	return moved


func test_gesto_pequeno_anda_em_passo_largo() -> void:
	for activity: Patron.Activity in [Patron.Activity.DRINK, Patron.Activity.BARTEND]:
		var body: Patron = _patron(activity)
		var before: float = _at(body)
		assert_between(_moves(body, 60), 29, 31, body._clip)
		var gone: float = fposmod(_at(body) - before, body._player.current_animation_length)
		var due: float = fposmod(1.0, body._player.current_animation_length)
		assert_almost_eq(gone, due, 0.05, "e sem perder tempo")


func test_a_banda_e_os_gestos_andam_a_cada_quadro() -> void:
	assert_eq(_moves(_patron(Patron.Activity.DRUMS), 60), 60)
	var barman: Patron = _patron(Patron.Activity.BARTEND)
	barman.act("serve")
	assert_eq(_moves(barman, 30), 30, "servir é gesto largo")


func test_fora_da_tela_nao_mexe_e_volta_no_compasso() -> void:
	var drummer: Patron = _patron(Patron.Activity.DRUMS)
	var twin: Patron = _patron(Patron.Activity.DRUMS)
	drummer.on_screen = false
	assert_eq(_moves(drummer, 45), 0)
	assert_eq(_moves(twin, 45), 45)
	drummer.on_screen = true
	drummer._process(TICK)
	twin._process(TICK)
	assert_almost_eq(_at(drummer), _at(twin), 0.001, "a banda continua junta")
