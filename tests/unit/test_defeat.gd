extends GutTest
## Da queda do último agente até a saída da missão: a cena de morte, e a mesma espera para todos.

const BUNKER: PackedScene = preload("res://levels/bunker/bunker.tscn")
const STEP: float = 1.0 / 60.0
## Com menos que isto falta só escurecer.
const DARK: int = 40

var _director: BunkerDirector


func before_each() -> void:
	seed(7)
	var room: Node = BUNKER.instantiate()
	(room.get_node("Player") as AgentCube).is_player = false
	_director = room.get_node("Director")
	_director.rng.seed = 7
	add_child_autofree(room)
	_director.set_physics_process(false)


func after_each() -> void:
	GameSettings._values["kill_cam"] = true
	if is_instance_valid(Online.live):
		Online.live.free()
	Online.live = null
	PathGrid.current = null


func _lose() -> void:
	var blow: AttackData = AttackData.new()
	blow.damage = 9999.0
	for agent: AgentCube in _director.squad.members:
		agent.damageable.take_hit(blow, Vector3.ZERO, Vector3.ZERO)


func _show() -> KillCam:
	for node: Node in _director.get_children():
		if node is KillCam and not node.is_queued_for_deletion():
			return node as KillCam
	return null


## Um quadro do jogo: primeiro o diretor, depois a cena que ele abriu.
func _frame() -> void:
	var show: KillCam = _show()
	_director._physics_process(STEP)
	if show:
		show._physics_process(STEP)
		if show.is_queued_for_deletion():
			show.free()


func _frames_to_leave() -> int:
	var count: int = 0
	while _director._leave_left > DARK and count < 2000:
		_frame()
		count += 1
	return count


func test_a_ultima_morte_ganha_uma_cena() -> void:
	_lose()
	assert_eq(_director.stage, BunkerDirector.Stage.LEAVING)
	for i: int in BunkerDirector.FALL_FRAMES - 1:
		_frame()
	assert_null(_show(), "primeiro se vê a queda")
	_frame()
	assert_not_null(_show())


func test_sozinho_da_para_pular_a_cena() -> void:
	_lose()
	for i: int in BunkerDirector.FALL_FRAMES:
		_frame()
	var show: KillCam = _show()
	show.finished.emit()
	show.free()
	assert_eq(_frames_to_leave(), BunkerDirector.LEAVE_FRAMES - DARK, "sai logo depois")


func test_sem_cenas_de_morte_nao_ha_espera() -> void:
	GameSettings.value("kill_cam")
	GameSettings._values["kill_cam"] = false
	_lose()
	assert_eq(_frames_to_leave(), BunkerDirector.FALL_FRAMES + BunkerDirector.LEAVE_FRAMES - DARK)


## Uma máquina com a cena ligada e outra sem ela saem da missão no mesmo quadro.
func test_no_online_todos_esperam_igual_e_so_uma_cena() -> void:
	Online.live = Online.new()
	Online.live._playing = true
	GameSettings.value("kill_cam")
	var due: int = BunkerDirector.FALL_FRAMES + KillCam.FRAMES + BunkerDirector.LEAVE_FRAMES - DARK
	_lose()
	assert_eq(_frames_to_leave(), due, "com a cena")
	_director.stage = BunkerDirector.Stage.EXPLORE
	GameSettings._values["kill_cam"] = false
	_director._fail()
	assert_eq(_frames_to_leave(), due, "sem a cena")
