class_name HeroCall
extends Node3D
## Onde o 3 chama o herói. O jogador escolhe pisando no nome; o 3 faz a chamada ali. Sem
## escolha, o 3 lê a cena: água pede o Shark, refém pede o Quickstep.

signal called(data: HeroData)

const PATHS: Array[String] = [
	"res://data/hero_shark.tres",
	"res://data/hero_quickstep.tres",
	"res://data/hero_meteor.tres",
]
const HOLD: float = 300.0
const SPACING: float = 2.9
const PICK: float = 1.2
const LOCKED: Color = Color(0.5, 0.5, 0.54)

var chosen: int = 0

var _squad: Squad
var _heroes: Array[HeroData] = []
var _labels: Array[Label3D] = []
var _station: Station


static func load_heroes() -> Array[HeroData]:
	var all: Array[HeroData] = []
	for path: String in PATHS:
		all.append(load(path) as HeroData)
	return all


## As letras vão de F a A: quanto menor, mais alto o grau.
static func is_unlocked(data: HeroData, letter: String) -> bool:
	return data.unlock_letter.is_empty() or letter <= data.unlock_letter


func setup(squad: Squad, first: int) -> void:
	_squad = squad
	chosen = first


func _ready() -> void:
	_heroes = load_heroes()
	for i: int in _heroes.size():
		var label: Label3D = Label3D.new()
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		label.no_depth_test = true
		label.font_size = 60
		label.outline_size = 18
		label.pixel_size = 0.007
		label.position = _spot(i) + Vector3.UP * 1.3
		add_child(label)
		_labels.append(label)
	_station = Station.new().setup(_squad, 3, HOLD)
	_station.color = _heroes[chosen].color
	_station.position = _spot(chosen)
	_station.done.connect(_on_done)
	add_child(_station)
	_refresh()


func _physics_process(_delta: float) -> void:
	for i: int in _heroes.size():
		if i == chosen or not _is_free(i):
			continue
		var to: Vector3 = _squad.player.global_position - to_global(_spot(i))
		if Vector2(to.x, to.z).length() <= PICK:
			chosen = i
			_station.position = _spot(i)
			_station.restart()
			_refresh()


func _is_free(index: int) -> bool:
	return is_unlocked(_heroes[index], _squad.player.tag.right(1))


func _spot(index: int) -> Vector3:
	return Shop.SCREEN_RIGHT * (index - 1) * SPACING


func _refresh() -> void:
	for i: int in _heroes.size():
		var hero: HeroData = _heroes[i]
		var open: bool = _is_free(i)
		_labels[i].text = hero.display_name.to_upper()
		if not open:
			_labels[i].text += "\ngrau %s" % hero.unlock_letter
		elif i == chosen:
			_labels[i].text += "\n%s" % hero.pitch
		_labels[i].modulate = hero.color.lightened(0.3) if open else LOCKED
		_labels[i].scale = Vector3.ONE * (1.25 if i == chosen else 0.85)


func _on_done() -> void:
	called.emit(_heroes[chosen])
