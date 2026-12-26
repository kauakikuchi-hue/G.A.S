class_name FallClock
extends RefCounted
## Quanto falta para um mutante caído levantar, e o tempo de ficar de pé. Sem nada visual.

const RISE_FRAMES: int = 30

var left: int = 0
var total: int = 1
## Alguém está finalizando: o tempo para.
var held: bool = false
## O Devorador está comendo: o tempo para, mas ainda dá para finalizar.
var paused: bool = false
## Fração da vida com que ele volta.
var health: float = 0.5

var _rising: int = 0
var _wanted_at: int = -10


func start(frames: int, health_back: float) -> void:
	total = maxi(frames, 1)
	left = total
	health = health_back
	_rising = 0
	held = false
	paused = false


func stop() -> void:
	left = 0
	held = false
	_rising = 0
	_wanted_at = -10


## Levanta já, com esta fração da vida.
func call_up(health_back: float) -> void:
	health = health_back
	paused = false
	left = mini(left, 1)


func begin_rise() -> void:
	stop()
	_rising = RISE_FRAMES


func is_rising() -> bool:
	return _rising > 0


## Um quadro ficando de pé. Falso quando já está.
func tick_rise() -> bool:
	if _rising <= 0:
		return false
	_rising -= 1
	return true


## De 0 a 1 enquanto fica de pé.
func rise_progress() -> float:
	return 1.0 - float(_rising) / RISE_FRAMES


## Um jogador finalizaria este agora, se apertasse o golpe. Vale por um instante.
func want() -> void:
	_wanted_at = SimClock.now()


func is_wanted() -> bool:
	return SimClock.now() - _wanted_at <= 2


func is_running() -> bool:
	return left > 0


## Um quadro no chão. Verdadeiro quando a contagem acaba.
func tick() -> bool:
	if held or paused or left <= 0:
		return false
	left -= 1
	return left == 0


## 1 ao cair, 0 ao levantar.
func progress() -> float:
	return float(left) / total
