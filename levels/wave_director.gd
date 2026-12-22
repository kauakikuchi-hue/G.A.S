class_name WaveDirector
extends Node3D
## Manda ondas cada vez mais difíceis. Cada filho Marker3D é um ponto de entrada.
## A missão acaba na última onda ou quando a equipe inteira cai, e os dois casos levam ao
## clube.

signal wave_started(number: int)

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

var wave: int = 0
## A missão acabou; falta só sair.
var leaving: bool = false
var won: bool = false

var _wave_offset: int = 0
var _pause_left: int = 0
var _alive: Array[EnemyCube] = []

@onready var _player: AgentCube = get_node(player_path)
@onready var _shop: Shop = get_node_or_null(shop_path)
@onready var _squad: Squad = get_node_or_null(squad_path)


func _ready() -> void:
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
	if not _alive.is_empty():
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
	var list: Array[PackedScene] = []
	for i: int in WaveData.count_at(data.brutes, wave + _wave_offset):
		list.append(brute)
	for i: int in WaveData.count_at(data.shooters, wave + _wave_offset):
		list.append(shooter)
	for i: int in WaveData.count_at(data.chargers, wave + _wave_offset):
		list.append(charger)
	for i: int in WaveData.count_at(data.grunts, wave + _wave_offset):
		list.append(grunt)
	var points: Array[Vector3] = _far_points()
	for i: int in list.size():
		var spread: Vector3 = Vector3.RIGHT.rotated(Vector3.UP, i * 2.4) * (i / points.size()) * 1.3
		_spawn(list[i], i, points[i % points.size()] + spread)
	wave_started.emit(wave)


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
	_alive.erase(enemy)
	Coin.drop(get_parent(), enemy.global_position, enemy.stats.money, _player)
	if not _alive.is_empty():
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
	if _shop:
		var team: Array[AgentCube] = []
		if _squad:
			team = _squad.standing()
		_shop.open(_player, "VOLTAR AO CLUBE" if leaving else "ONDA %d" % (wave + 1), team)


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
	get_tree().call_group(Coin.GROUP, "queue_free")
	if _shop:
		_shop.close()
	wave = 0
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
	Session.finish_mission(_player, won, lost)
	Session.travel(get_parent(), _player, Session.LOBBY, _squad)
