class_name Darts
extends Node3D
## Alvo de dardos. A mira passeia sozinha pelo alvo e o botão solta o dardo: acertar é escolher a
## hora. Três dardos fecham a partida, e a lousa guarda a melhor. A conta sai só do relógio das
## regras, então dá igual em todas as máquinas.

const BEST: StringName = &"darts_best"
const DART: PackedScene = preload("res://levels/base/props/dart.glb")
const ROUND: int = 3
const WAIT_FRAMES: int = 24
const FLIGHT: float = 0.14
## Os números em volta do alvo, começando de cima, no sentido do relógio.
const SLICES: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
## Raios em metros: mosca, anel verde, triplo e duplo.
const BULL: float = 0.024
const OUTER_BULL: float = 0.05
const TRIPLE: Vector2 = Vector2(0.19, 0.215)
const DOUBLE: Vector2 = Vector2(0.34, 0.365)
## Até onde a mira vai, e de quantos em quantos quadros ela volta, em x e em y.
const SWAY: float = 0.3
const PACE: Vector2 = Vector2(97.0, 71.0)
const FACE: float = 0.1

@export var spot: InteractSpot
@export var aim: Node3D
@export var total_text: Label3D
@export var best_text: Label3D

var _wait: int = 0
var _total: int = 0
var _darts: Array[Node3D] = []


func _ready() -> void:
	spot.used.connect(_throw.unbind(1))
	_write()


func thrown() -> int:
	return _darts.size()


func total() -> int:
	return _total


## Onde a mira está neste quadro, em metros a partir da mosca.
static func aim_at(frame: int) -> Vector2:
	return Vector2(sin(frame * TAU / PACE.x), sin(frame * TAU / PACE.y + 0.9)) * SWAY


static func points_at(at: Vector2) -> int:
	var far: float = at.length()
	if far <= BULL:
		return 50
	if far <= OUTER_BULL:
		return 25
	if far > DOUBLE.y:
		return 0
	var turn: float = fposmod(atan2(at.x, at.y) / TAU + 0.025, 1.0)
	var points: int = SLICES[floori(turn * 20.0) % 20]
	if far >= TRIPLE.x and far <= TRIPLE.y:
		return points * 3
	return points * 2 if far >= DOUBLE.x else points


func _physics_process(_delta: float) -> void:
	_wait = maxi(_wait - 1, 0)
	var at: Vector2 = aim_at(SimClock.now())
	aim.position = Vector3(at.x, at.y, FACE + 0.02)
	aim.visible = _wait == 0


func _throw() -> void:
	if _wait > 0:
		return
	_wait = WAIT_FRAMES
	if _darts.size() == ROUND:
		for old: Node3D in _darts:
			old.queue_free()
		_darts.clear()
		_total = 0
	var at: Vector2 = aim_at(SimClock.now())
	_total += points_at(at)
	_fly(at)
	if _darts.size() == ROUND and _total > TrophyBook.count(BEST):
		TrophyBook.reach(BEST, _total)
		TrophyBook.save()
	_write()


func _fly(at: Vector2) -> void:
	var dart: Node3D = DART.instantiate() as Node3D
	var home: Vector3 = Vector3(at.x, at.y, FACE)
	dart.position = home + Vector3(0.0, 0.05, 1.7)
	add_child(dart)
	_darts.append(dart)
	var flight: Tween = dart.create_tween()
	flight.tween_property(dart, "position", home, FLIGHT)
	flight.tween_callback(func() -> void: Sfx.once(self, &"base_dart", -10.0))


func _write() -> void:
	total_text.text = str(_total)
	best_text.text = str(TrophyBook.count(BEST))
