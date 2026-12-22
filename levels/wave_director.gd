class_name WaveDirector
extends Node3D
## Manda ondas cada vez mais difíceis. Cada filho Marker3D é um ponto de entrada.
## A missão acaba na última onda ou quando a equipe inteira cai, e os dois casos levam ao
## clube.

signal wave_started(number: int)

## Quadros entre a marca no chão e a entrada do reforço.
const FLANK_WARNING: int = 60
## O reforço não entra mais perto que isto do jogador.
const FLANK_MIN: float = 6.0
## Depois de "--" na linha de comando: começa na onda do Devorador, já mini-chefe.
const TRAINING_ARG: String = "chefe"
const GHOST_COLOR: Color = Color(0.95, 0.2, 0.15, 0.4)

@export var data: WaveData
@export var player_path: NodePath
## Vazio = as ondas seguem direto, sem loja.
@export var shop_path: NodePath
## Vazio = o jogador luta sozinho, e a queda dele encerra a missão.
@export var squad_path: NodePath
@export var grunt: PackedScene
@export var charger: PackedScene
@export var brute: PackedScene
@export var shooter: PackedScene
@export var binder: PackedScene
@export var devourer: PackedScene

var wave: int = 0
## A missão acabou; falta só sair.
var leaving: bool = false
var won: bool = false
## O Devorador entra já como mini-chefe.
var training: bool = false

var _wave_offset: int = 0
var _pause_left: int = 0
var _alive: Array[EnemyCube] = []
## Reforço que ainda falta entrar, e a espera depois da marca.
var _flank_left: int = 0
var _flank_wait: int = 0
var _flank_spot: Vector3 = Vector3.ZERO
var _group_size: int = 0
## Próxima onda já decidida: {"scene", "spot"} por inimigo.
var _plan: Array[Dictionary] = []
var _ghosts: Array[MeshInstance3D] = []

@onready var _player: AgentCube = get_node(player_path)
@onready var _shop: Shop = get_node_or_null(shop_path)
@onready var _squad: Squad = get_node_or_null(squad_path)


func _ready() -> void:
	if TRAINING_ARG in OS.get_cmdline_user_args():
		# Treino não mexe na run de verdade.
		RunSave.path = "user://treino_run.json"
		training = true
		wave = data.devourer_wave - 1
	Session.restore(_player)
	_wave_offset = GradeTable.load_table().of_tag(_player.tag).wave_offset
	_pause_left = data.pause_frames
	if _squad:
		_squad.assemble(_player)
		_squad.wiped.connect(_fail)
		_squad.control_changed.connect(_on_control_changed)
	else:
		_player.damageable.died.connect(_fail)


func alive_count() -> int:
	return _alive.size()


func _physics_process(_delta: float) -> void:
	if _flank_wait > 0:
		_flank_wait -= 1
		if _flank_wait == 0:
			_enter_flank()
	if not _alive.is_empty() or _flank_left > 0:
		return
	if _shop and _shop.is_open():
		return
	if leaving:
		_leave()
		return
	_pause_left -= 1
	if _pause_left <= 0 and (_squad or not _player.is_down()):
		_start_wave(wave + 1)


func _start_wave(number: int) -> void:
	wave = number
	_pause_left = data.pause_frames
	if _plan.is_empty():
		_make_plan(wave)
	for i: int in _plan.size():
		_spawn(_plan[i]["scene"], i, _plan[i]["spot"])
	_group_size = _plan.size()
	_flank_left = WaveData.count_at(data.flank, wave + _wave_offset)
	_plan.clear()
	_clear_ghosts()
	if training and wave == data.devourer_wave:
		for enemy: EnemyCube in _alive.duplicate():
			if enemy is EnemyDevourer:
				(enemy as EnemyDevourer).feast(_alive.duplicate())
	wave_started.emit(wave)


## Decide quem entra na onda e por onde.
func _make_plan(number: int) -> void:
	var at: int = number + _wave_offset
	var list: Array[PackedScene] = []
	for i: int in WaveData.count_at(data.brutes, at):
		list.append(brute)
	for i: int in WaveData.count_at(data.shooters, at):
		list.append(shooter)
	for i: int in WaveData.count_at(data.binders, at):
		list.append(binder)
	for i: int in WaveData.count_at(data.chargers, at):
		list.append(charger)
	for i: int in WaveData.count_at(data.grunts, at):
		list.append(grunt)
	if number == data.devourer_wave and list.size() > 3:
		list[-1] = devourer
	var points: Array[Vector3] = _far_points()
	for i: int in list.size():
		var spread: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (i / points.size()) * 1.3
		_plan.append({"scene": list[i], "spot": points[i % points.size()] + spread})


## Caminho Reconhecimento do 3: vultos vermelhos onde a próxima onda vai entrar.
func _show_ghosts() -> void:
	for entry: Dictionary in _plan:
		var box: BoxMesh = BoxMesh.new()
		box.size = _stats_of(entry["scene"]).body_size
		box.material = GasFx.material(GHOST_COLOR)
		var ghost: MeshInstance3D = MeshInstance3D.new()
		ghost.mesh = box
		ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ghost)
		var spot: Vector3 = entry["spot"]
		ghost.global_position = spot + Vector3.UP * box.size.y * 0.5
		_ghosts.append(ghost)


## Lê a ficha do inimigo na cena, sem criar o inimigo.
func _stats_of(scene: PackedScene) -> EnemyStats:
	var state: SceneState = scene.get_state()
	while state:
		for i: int in state.get_node_property_count(0):
			if state.get_node_property_name(0, i) == &"stats":
				return state.get_node_property_value(0, i) as EnemyStats
		state = state.get_base_scene_state()
	return null


func _clear_ghosts() -> void:
	for ghost: MeshInstance3D in _ghosts:
		ghost.queue_free()
	_ghosts.clear()


## Entradas longe do jogador, para ninguém nascer em cima dele.
func _far_points() -> Array[Vector3]:
	var points: Array[Vector3] = []
	for child: Node in get_children():
		var marker: Marker3D = child as Marker3D
		if marker:
			points.append(marker.global_position)
	var from: Vector3 = _player.global_position
	points.sort_custom(
		func(a: Vector3, b: Vector3) -> bool:
			return a.distance_squared_to(from) > b.distance_squared_to(from)
	)
	return points.slice(0, maxi(points.size() - 1, 1))


func _spawn(scene: PackedScene, index: int, pos: Vector3) -> void:
	var enemy: EnemyCube = scene.instantiate()
	enemy.position = get_parent_node_3d().to_local(pos)
	get_parent().add_child(enemy)
	enemy.start_with_attack(index)
	_alive.append(enemy)
	(enemy.get_node("Damageable") as Damageable).died.connect(_on_enemy_died.bind(enemy))


func _on_enemy_died(enemy: EnemyCube) -> void:
	# A equipe caiu no mesmo golpe: a missão já acabou.
	if leaving:
		return
	_alive.erase(enemy)
	Coin.drop(get_parent(), enemy.global_position, enemy.stats.money, _player)
	if _flank_left > 0 and _flank_wait == 0 and _alive.size() * 2 <= _group_size:
		_call_flank(enemy.global_position)
	if not _alive.is_empty() or _flank_left > 0:
		return
	if _squad:
		_squad.rest(data.heal_on_clear)
	else:
		_player.damageable.heal(data.heal_on_clear)
	get_tree().call_group(Coin.GROUP, "rush")
	leaving = wave >= data.mission_waves
	won = leaving
	if _squad:
		_squad.control.leave_fallen()
	if _squad and not leaving and _squad.skill(3, &"recon") > 0.0:
		_make_plan(wave + 1)
		_show_ghosts()
	if _shop:
		var team: Array[AgentCube] = []
		if _squad:
			team = _squad.standing()
		_shop.open(_player, "VOLTAR AO CLUBE" if leaving else "ONDA %d" % (wave + 1), team)


## Marca no chão a entrada do lado oposto ao da luta.
func _call_flank(fight: Vector3) -> void:
	var here: Vector3 = _player.global_position
	var front: Vector3 = (fight - here).normalized()
	var points: Array[Vector3] = _far_points()
	_flank_spot = points[0]
	var best: float = INF
	for point: Vector3 in points:
		var to: Vector3 = point - here
		var score: float = to.normalized().dot(front)
		if to.length() >= FLANK_MIN and score < best:
			best = score
			_flank_spot = point
	_flank_wait = FLANK_WARNING
	var warning: GroundWarning = GroundWarning.new()
	add_child(warning)
	warning.show_at(_flank_spot, 1.8)
	var tween: Tween = warning.create_tween()
	var seconds: float = float(FLANK_WARNING) / Engine.physics_ticks_per_second
	tween.tween_method(warning.set_progress, 0.0, 1.0, seconds)
	tween.tween_callback(warning.queue_free)


func _enter_flank() -> void:
	for i: int in _flank_left:
		var spread: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * TAU / _flank_left) * 0.9
		_spawn(charger if i % 2 == 1 else grunt, i, _flank_spot + spread)
	_flank_left = 0


func _on_control_changed(agent: AgentCube) -> void:
	_player = agent
	get_tree().call_group(Coin.GROUP, "retarget", agent)
	if _shop:
		_shop.set_agent(agent)


func _fail() -> void:
	leaving = true
	won = false
	for enemy: EnemyCube in _alive:
		enemy.queue_free()
	_alive.clear()
	_flank_left = 0
	_flank_wait = 0
	get_tree().call_group(Coin.GROUP, "queue_free")
	if _shop:
		_shop.close()
	wave = 0
	_plan.clear()
	_clear_ghosts()
	_pause_left = data.pause_frames


## Volta ao clube. Quem se perdeu é trocado por um recruta. Se a equipe inteira caiu, só
## parte do dinheiro passa adiante.
func _leave() -> void:
	_pause_left -= 1
	if _pause_left > 0 and not won:
		return
	leaving = false
	wave = 0
	if _squad:
		_squad.control.leave_fallen()
	var lost: int = _squad.casualties() if _squad else int(not won)
	if _player.is_down():
		_player.get_up(1.0)
		_player.wallet.inherit(_player.stats.money_kept)
		_player.new_recruit()
	if won and _squad:
		for agent: AgentCube in _squad.members:
			if not _squad.is_lost(agent):
				agent.skills.learned.points += 1
	Session.finish_mission(_player, won, lost)
	Session.travel(get_parent(), _player, Session.LOBBY, _squad)
