class_name AgentBind
extends Node
## Agente preso ou lento por causa do controlador. Preso não anda nem esquiva, mas atira,
## golpeia e usa a mecânica dele.

const SLOWED: float = 0.5
## Depois de solto, quadros em que não pode ser preso de novo.
const FREE_FRAMES: int = 90
## O máximo que um agente fica no chão quando um colega o derruba.
const DAZE_LIMIT: int = 55

var _captor: EnemyCube
var _held_left: int = 0
var _slow_left: int = 0
var _free_left: int = 0
var _daze_left: int = 0

@onready var _agent: AgentCube = get_parent() as AgentCube


## Falso se ele acabou de se soltar de outra prisão ou já está preso.
func hold(captor: EnemyCube, frames: int) -> bool:
	if is_held() or _free_left > 0 or _agent.is_down():
		return false
	_captor = captor
	_held_left = frames
	return true


func slow(frames: int) -> void:
	_slow_left = maxi(_slow_left, frames)


## No chão, sem ferir: não anda nem age por estes quadros.
func daze(frames: int) -> void:
	_daze_left = maxi(_daze_left, frames)


func is_dazed() -> bool:
	return _daze_left > 0


func release() -> void:
	if _held_left > 0:
		_held_left = 0
		_free_left = FREE_FRAMES
	_captor = null


func is_held() -> bool:
	return _held_left > 0 or is_dazed()


## Quem prendeu; nulo se está solto.
func captor() -> EnemyCube:
	return _captor if is_held() and is_instance_valid(_captor) else null


## Fração da velocidade de andar.
func speed() -> float:
	if is_held():
		return 0.0
	return SLOWED if _slow_left > 0 else 1.0


func _physics_process(_delta: float) -> void:
	_slow_left = maxi(_slow_left - 1, 0)
	_free_left = maxi(_free_left - 1, 0)
	if is_dazed():
		_daze_left -= 1
		_agent.interrupt_actions()
	if _held_left <= 0:
		return
	_held_left -= 1
	if _held_left == 0 or not is_instance_valid(_captor) or _agent.is_down():
		_held_left = maxi(_held_left, 1)
		release()
