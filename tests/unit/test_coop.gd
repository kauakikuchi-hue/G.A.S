extends GutTest
## Co-op na mesma tela: cada controle mexe só no próprio agente.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const PAD: int = 6

var _squad: Squad
var _player: AgentCube


func before_each() -> void:
	Session.clear()
	Party.clear()
	var floor_body: StaticBody3D = StaticBody3D.new()
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(120, 1, 120)
	shape.shape = box
	shape.position.y = -0.5
	floor_body.add_child(shape)
	add_child_autofree(floor_body)
	_player = AGENT.instantiate()
	_player.tag = "1F"
	add_child_autofree(_player)
	_squad = Squad.new()
	_squad.data = load("res://data/squad.tres")
	_squad.brain = load("res://data/brain.tres")
	add_child_autofree(_squad)
	_squad.assemble(_player)


func after_each() -> void:
	_push(0.0)
	Party.clear()
	Session.clear()


func _start(device: int) -> void:
	_tap(device, JOY_BUTTON_START)


func _tap(device: int, button: JoyButton) -> void:
	var event: InputEventJoypadButton = InputEventJoypadButton.new()
	event.device = device
	event.button_index = button
	for down: bool in [true, false]:
		event = event.duplicate() as InputEventJoypadButton
		event.pressed = down
		Input.parse_input_event(event)
		Input.flush_buffered_events()


## Entra e carimba o primeiro número livre na vaga de canto.
func _join(device: int) -> void:
	_start(device)
	_tap(device, JOY_BUTTON_A)
	await wait_physics_frames(SelectCorner.STAMP_FRAMES + 3)


func _push(amount: float) -> void:
	var event: InputEventJoypadMotion = InputEventJoypadMotion.new()
	event.device = PAD
	event.axis = JOY_AXIS_LEFT_X
	event.axis_value = amount
	Input.parse_input_event(event)
	Input.flush_buffered_events()


func test_start_entra_e_sai() -> void:
	await _join(PAD)
	assert_eq(Party.guests.size(), 1)
	var guest: AgentCube = _squad.party.agent_of(Party.guests[0])
	assert_eq(guest.number(), 2, "o próximo número livre")
	assert_true(guest.is_player)
	assert_eq(_squad.party.people().size(), 2)
	_start(PAD)
	assert_eq(Party.guests.size(), 0)
	assert_false(guest.is_player, "a IA assume de novo")


func test_o_controle_do_convidado_so_mexe_no_agente_dele() -> void:
	await _join(PAD)
	var guest: AgentCube = _squad.party.agent_of(Party.guests[0])
	var before: Vector3 = guest.global_position
	var mine: Vector3 = _player.global_position
	_push(1.0)
	await wait_physics_frames(20)
	assert_gt(guest.global_position.distance_to(before), 0.8)
	assert_lt(_player.global_position.distance_to(mine), 0.1)
	assert_eq(_player.input_direction(), Vector3.ZERO)


func test_dois_jogadores_nunca_no_mesmo_agente() -> void:
	await _join(PAD)
	assert_false(_squad.control.take_number(2), "já é do convidado")
	assert_true(_squad.control.take_number(3))
	assert_false(_squad.party.take(Party.guests[0], _squad.player))
	assert_true(_squad.party.take_next(Party.guests[0]))
	assert_eq(_squad.party.agent_of(Party.guests[0]).number(), 4, "pula o 3")


func test_convidado_que_cai_assume_outro() -> void:
	await _join(PAD)
	var guest: AgentCube = _squad.party.agent_of(Party.guests[0])
	var hit: AttackData = AttackData.new()
	hit.damage = 999.0
	hit.hitstop_frames = 0
	guest.damageable.take_hit(hit, Vector3.ZERO, Vector3.ZERO)
	await wait_physics_frames(SquadParty.FALL_FRAMES + 3)
	var next: AgentCube = _squad.party.agent_of(Party.guests[0])
	assert_ne(next, guest)
	assert_false(next.is_down())


func test_convidado_nao_foge_da_tela() -> void:
	await _join(PAD)
	var guest: AgentCube = _squad.party.agent_of(Party.guests[0])
	_push(1.0)
	await wait_physics_frames(240)
	var away: float = guest.global_position.distance_to(_player.global_position)
	assert_lt(away, SquadParty.LEASH + 0.6)
	guest.global_position = _player.global_position + Vector3(40, 0, 0)
	await wait_physics_frames(3)
	assert_lt(guest.global_position.distance_to(_player.global_position), 3.0)


func test_cabem_cinco_e_o_lugar_continua_no_outro_mapa() -> void:
	for device: int in range(PAD, PAD + 6):
		await _join(device)
	assert_eq(Party.guests.size(), 4)
	assert_eq(_squad.party.people().size(), 5)
	var other: Squad = Squad.new()
	other.data = _squad.data
	other.brain = _squad.brain
	var body: AgentCube = AGENT.instantiate()
	add_child_autofree(body)
	add_child_autofree(other)
	other.assemble(body)
	assert_eq(other.party.people().size(), 5)


func _hold_mark(frames: int) -> void:
	Input.action_press(&"mark")
	await wait_physics_frames(frames)
	Input.action_release(&"mark")
	await wait_physics_frames(3)


func test_toque_aponta_e_segurar_avisa_perigo() -> void:
	await _hold_mark(4)
	var first: Node3D = _squad.marks.mark_of(0)
	assert_not_null(first)
	assert_null(_squad.marks.target_of(0), "sem mutante, aponta o chão")
	await _hold_mark(QuickMarks.HOLD_FRAMES + 6)
	assert_ne(_squad.marks.mark_of(0), first, "o novo substitui o antigo")
	assert_true(
		_squad.marks.mark_of(0).get_children().any(func(n: Node) -> bool: return n is Label3D)
	)


func test_toque_no_mutante_marca_e_segue_ate_ele_cair() -> void:
	var enemy: EnemyCube = (load("res://enemies/enemy_brute.tscn") as PackedScene).instantiate()
	enemy.position = Vector3(5, 0, 0)
	add_child_autofree(enemy)
	await wait_physics_frames(3)
	_squad.marks.put(_player, QuickMarks.Kind.ENEMY, enemy.global_position)
	assert_eq(_squad.marks.target_of(0), enemy)
	enemy.global_position.x = 7.0
	await wait_physics_frames(2)
	assert_almost_eq(_squad.marks.mark_of(0).global_position.x, enemy.global_position.x, 0.3)
	enemy.life.health = 0.0
	await wait_physics_frames(2)
	assert_null(_squad.marks.mark_of(0))
