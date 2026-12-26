class_name DownClock
extends RefCounted
## Tempo que um agente caído tem para ser levantado. Sem nada visual.

enum Event { NONE, SAVED, LOST }

var data: SquadData
var falls: int = 0
var down: bool = false
## Não dá mais para levantar nesta missão.
var lost: bool = false
## O Memorial já vem levantá-lo: a contagem não vale.
var promised: bool = false
var left: int = 0
## Quadros no chão nesta queda.
var age: int = 0

var _progress: float = 0.0
## Tempo gasto que ainda não completou um quadro.
var _spent: float = 0.0


func _init(squad_data: SquadData) -> void:
	data = squad_data


## Quadros de janela na queda de número `fall_count` (a partir de 1).
static func window(squad_data: SquadData, fall_count: int) -> int:
	var halved: int = squad_data.first_window_frames >> mini(fall_count - 1, 30)
	return maxi(halved, squad_data.min_window_frames)


func fall() -> void:
	falls += 1
	down = true
	age = 0
	left = window(data, falls)
	_progress = 0.0
	_spent = 0.0


## Outro agente ocupa o lugar: a conta de quedas recomeça.
func replace() -> void:
	falls = 0
	down = false
	lost = false
	promised = false


func give_up() -> void:
	if down:
		down = false
		lost = true


## Um quadro caído. Com o médico perto, o tempo para e o levantar avança. `patience` acima de 1
## faz a janela durar mais.
func tick(medic_near: bool, speed: float = 1.0, patience: float = 1.0) -> Event:
	if not down:
		return Event.NONE
	age += 1
	if medic_near:
		_progress += speed
		if _progress >= data.revive_frames:
			down = false
			return Event.SAVED
		return Event.NONE
	_progress = maxf(_progress - 1.0, 0.0)
	_spent += 1.0 / patience
	if _spent >= 1.0:
		_spent -= 1.0
		left -= 1
	if left > 0:
		return Event.NONE
	give_up()
	return Event.LOST


func progress() -> float:
	return _progress / data.revive_frames if down else 0.0
