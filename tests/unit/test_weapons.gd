extends GutTest
## Pente, recarga e troca de arma.

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")

var _pistol: WeaponData = load("res://data/weapon_pistol.tres")
var _sniper: WeaponData = load("res://data/weapon_sniper.tres")
var _rifle: WeaponData = load("res://data/weapon_rifle.tres")
var _agent: AgentCube


func before_each() -> void:
	_agent = AGENT.instantiate()
	_agent.is_player = false
	add_child_autofree(_agent)


func _shot() -> AgentShot:
	return _agent.get_node("Shot") as AgentShot


func _tick(mag: WeaponMagazine, frames: int) -> void:
	for i: int in frames:
		mag.tick()


func test_cada_numero_tem_a_arma_do_gdd() -> void:
	var all: Array[WeaponData] = _shot().weapons
	for n: int in [1, 3, 5]:
		assert_eq(WeaponData.for_number(all, n), _pistol)
	assert_eq(WeaponData.for_number(all, 2), _sniper)
	assert_eq(WeaponData.for_number(all, 4), _rifle)


func test_recarga_do_pente_so_enche_no_fim() -> void:
	var mag: WeaponMagazine = WeaponMagazine.new(_pistol)
	assert_false(mag.start_reload(), "pente cheio não recarrega")
	for i: int in 4:
		mag.spend()
	assert_true(mag.start_reload())
	assert_false(mag.can_fire(), "não atira durante a recarga do pente")
	_tick(mag, _pistol.reload_frames - 1)
	assert_eq(mag.rounds, _pistol.magazine_size - 4)
	assert_eq(mag.tick(), WeaponMagazine.Event.DONE)
	assert_eq(mag.rounds, _pistol.magazine_size)


func test_interromper_o_pente_perde_o_progresso() -> void:
	var mag: WeaponMagazine = WeaponMagazine.new(_pistol)
	mag.spend()
	mag.start_reload()
	_tick(mag, 60)
	mag.interrupt()
	_tick(mag, 60)
	assert_eq(mag.rounds, _pistol.magazine_size - 1)


func test_bala_em_bala_aproveita_as_que_entraram() -> void:
	var mag: WeaponMagazine = WeaponMagazine.new(_sniper)
	for i: int in _sniper.magazine_size:
		mag.spend()
	assert_false(mag.spend(), "vazio não atira")
	mag.start_reload()
	_tick(mag, _sniper.reload_frames * 2 + 5)
	assert_eq(mag.rounds, 2)
	assert_true(mag.spend(), "atira no meio da recarga")
	assert_false(mag.is_reloading())
	assert_eq(mag.rounds, 1)


func test_esvaziar_recarrega_sozinho() -> void:
	_shot().magazine.rounds = 1
	_shot().begin_aim()
	_shot().release()
	await wait_physics_frames(_pistol.shot.startup_frames + _pistol.shot.recovery_frames + 8)
	assert_true(_shot().magazine.is_reloading())
	await wait_physics_frames(_pistol.reload_frames + 3)
	assert_eq(_shot().magazine.rounds, _pistol.magazine_size)


func test_golpe_interrompe_a_recarga_e_esquiva_nao() -> void:
	_shot().magazine.rounds = 5
	_shot().reload()
	(_agent.get_node("Dodge") as AgentDodge).request()
	await wait_physics_frames(5)
	assert_true(_agent.is_dodging())
	assert_true(_shot().magazine.is_reloading(), "esquiva não interrompe")
	await wait_physics_frames(15)
	(_agent.get_node("Attack") as AgentAttack).request()
	assert_false(_shot().magazine.is_reloading(), "golpe interrompe")


func test_automatica_atira_segurando_e_para_ao_soltar() -> void:
	_agent.become_number(4)
	_shot().begin_aim()
	await wait_physics_frames(_rifle.shot.startup_frames + _rifle.shot.recovery_frames * 4)
	var after_hold: int = _shot().magazine.rounds
	assert_between(after_hold, _rifle.magazine_size - 6, _rifle.magazine_size - 3)
	_shot().release()
	await wait_physics_frames(40)
	assert_between(_shot().magazine.rounds, after_hold - 1, after_hold)
	assert_false(_shot().is_aiming())


func test_trocar_de_arma_guarda_as_balas() -> void:
	_shot().magazine.rounds = 3
	_agent.become_number(2)
	assert_eq(_agent.tag, "2A")
	assert_eq(_shot().magazine.rounds, _sniper.magazine_size)
	_agent.become_number(1)
	assert_eq(_shot().magazine.rounds, 3)
