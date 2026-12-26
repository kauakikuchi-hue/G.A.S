class_name RadioGame
extends RefCounted
## Um dos jogos do rádio: poucos segundos, uma ideia só. A regra lê o comando de quem joga, igual em
## todas as máquinas; o desenho usa uma tela de 460 por 270.

const RUNNING: int = 0
const HIT: int = 1
const MISS: int = -1

const SCREEN: Vector2 = Vector2(460.0, 270.0)
const ICE: Color = Color(0.66, 0.84, 1.0)
const DARK: Color = Color(0.15, 0.137, 0.173)
const GREY: Color = Color(0.29, 0.275, 0.322)
const SOFT: Color = Color(0.365, 0.35, 0.4)
const PICK: Color = Color(0.4, 0.17, 0.62)
const LEFT: StringName = &"move_left"
const RIGHT: StringName = &"move_right"
const UP: StringName = &"move_up"
const DOWN: StringName = &"move_down"
const PRESS: StringName = &"dodge"

var title: String = ""
var hint: String = ""
## Grupos de ações que aparecem como teclas no rodapé.
var keys: Array[Array] = []
## Quadros para acabar; estourou, errou.
var limit: int = 300
var age: int = 0


func begin(rng: RandomNumberGenerator) -> void:
	age = 0
	_deal(rng)


func step(pilot: Pilot) -> int:
	age += 1
	var end: int = _play(pilot)
	if end == RUNNING and age >= limit:
		return MISS
	return end


## De 1 a 0: o tempo que resta na rodada.
func time_left() -> float:
	return 1.0 - float(age) / limit


func paint(_on: CanvasItem) -> void:
	pass


func _deal(_rng: RandomNumberGenerator) -> void:
	pass


func _play(_pilot: Pilot) -> int:
	return RUNNING


## Para que lado o direcional aponta, de -1 a 1.
static func side(pilot: Pilot) -> float:
	return clampf(pilot.move().x, -1.0, 1.0)


static func shuffled(rng: RandomNumberGenerator, count: int) -> Array[int]:
	var deck: Array[int] = []
	for i: int in count:
		deck.insert(rng.randi_range(0, deck.size()), i)
	return deck


static func write(on: CanvasItem, at: Vector2, line: String, size: int, color: Color) -> void:
	on.draw_string(MenuStyle.HEAVY, at, line, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)
