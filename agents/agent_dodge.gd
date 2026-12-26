class_name AgentDodge
extends Node
## Esquiva: arranco curto que atravessa inimigos, sem levar dano, e cancela o golpe.

signal started

const BUFFER_FRAMES: int = 8
const WALLS_ONLY: int = 1

@export var data: DodgeData

var _frame: int = -1
var _cooldown: int = 0
var _buffer: int = 0
var _dir: Vector3 = Vector3.FORWARD
var _mask: int = 0

@onready var _agent: AgentCube = get_parent() as AgentCube
@onready var _damageable: Damageable = $"../Damageable"


func is_active() -> bool:
	return _frame >= 0


## Pede a esquiva; se não dá agora, o pedido vale por mais alguns quadros.
func request() -> void:
	_buffer = BUFFER_FRAMES


func cancel() -> void:
	_buffer = 0
	if is_active():
		_finish()


## O arranco em curso começa de novo, na mesma direção.
func renew() -> void:
	if is_active():
		_frame = 0


func clear_cooldown() -> void:
	_cooldown = 0


## Velocidade deste quadro da esquiva. Chamado pelo agente enquanto ela está ativa.
func step() -> Vector3:
	var t: float = float(_frame) / data.frames
	_damageable.invulnerable = _frame < data.invulnerable_frames
	if _frame % 3 == 0:
		_agent.leave_ghost()
	_frame += 1
	if _frame >= data.frames:
		_finish()
	return _dir * data.speed * lerpf(1.0, 0.5, t)


func _physics_process(_delta: float) -> void:
	if _agent.is_player and _agent.pilot.just_pressed(&"dodge"):
		request()
	if is_active():
		return
	_cooldown = maxi(_cooldown - 1, 0)
	if _buffer <= 0:
		return
	_buffer -= 1
	if _agent.bind.is_held() or _agent.finish.is_active():
		return
	if _cooldown == 0 and not _agent.is_down() and not _agent.hitstop.is_frozen():
		_start()


func _start() -> void:
	_buffer = 0
	_frame = 0
	_dir = _agent.input_direction()
	if _dir.length() < 0.1:
		_dir = _agent.facing()
	_dir = _dir.normalized()
	_agent.interrupt_actions()
	_agent.face_now(_dir)
	_mask = _agent.collision_mask
	_agent.collision_mask = WALLS_ONLY
	_damageable.invulnerable = true
	started.emit()


func _finish() -> void:
	_frame = -1
	_cooldown = data.cooldown_frames
	_damageable.invulnerable = false
	_agent.collision_mask = _mask
