class_name WaveDirector
extends Node3D
## Manda ondas cada vez mais difíceis. Cada filho Marker3D é um ponto de entrada.
## A missão acaba na última onda ou quando o jogador cai, e os dois casos levam ao clube.

signal wave_started(number: int)

@export var data: WaveData
@export var player_path: NodePath
## Vazio = as ondas seguem direto, sem loja.
@export var shop_path: NodePath
@export var ally_path: NodePath
@export var grunt: PackedScene
@export var charger: PackedScene
@export var brute: PackedScene

var wave: int = 0
## A missão acabou; falta só sair.
var leaving: bool = false
var won: bool = false
## Quedas nesta missão. Só o jogador conta, até os aliados terem IA.
var casualties: int = 0

var _wave_offset: int = 0
var _pause_left: int = 0
var _alive: Array[EnemyCube] = []

@onready var _player: AgentCube = get_node(player_path)
@onready var _shop: Shop = get_node_or_null(shop_path)


func _ready() -> void:
	Session.restore(_player)
	_wave_offset = GradeTable.load_table().of_tag(_player.tag).wave_offset
	var ally: AgentCube = get_node_or_null(ally_path)
	if ally:
		ally.become("%d%s" % [1 if _player.number() == 2 else 2, _player.tag.right(1)])
	_pause_left = data.pause_frames
	(_player.get_node("Damageable") as Damageable).died.connect(_restart)


func alive_count() -> int:
	return _alive.size()


func _physics_process(_delta: float) -> void:
	if not _alive.is_empty() or (_shop and _shop.is_open()):
		return
	if leaving:
		_leave()
		return
	_pause_left -= 1
	if _pause_left <= 0 and not _player.is_down():
		_start_wave(wave + 1)


func _start_wave(number: int) -> void:
	wave = number
	_pause_left = data.pause_frames
	var list: Array[PackedScene] = []
	for i: int in WaveData.count_at(data.brutes, wave + _wave_offset):
		list.append(brute)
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
	(_player.get_node("Damageable") as Damageable).heal(data.heal_on_clear)
	get_tree().call_group(Coin.GROUP, "rush")
	leaving = wave >= data.mission_waves
	won = leaving
	if _shop:
		_shop.open(_player, "VOLTAR AO CLUBE" if leaving else "ONDA %d" % (wave + 1))


func _restart() -> void:
	leaving = true
	won = false
	casualties += 1
	for enemy: EnemyCube in _alive:
		enemy.queue_free()
	_alive.clear()
	get_tree().call_group(Coin.GROUP, "queue_free")
	if _shop:
		_shop.close()
	wave = 0
	_pause_left = data.pause_frames


## Sai assim que o jogador estiver de pé (quem caiu já volta como recruta novo).
func _leave() -> void:
	if _player.is_down():
		return
	leaving = false
	wave = 0
	Session.finish_mission(_player, won, casualties)
	Session.travel(get_parent(), _player, Session.LOBBY)
