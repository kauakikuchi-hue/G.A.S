class_name Civilian
extends Node3D
## Refém do vilão: encolhido de medo até um agente encostar ou o Quickstep passar.

signal rescued

const REACH: float = 1.5
const FREE_FRAMES: int = 45
const RUN_SPEED: float = 5.5
const SIZE: float = 1.85
const MODELS: Array[PackedScene] = [
	preload("res://third_party/kenney_mini_characters/character-female-a.glb"),
	preload("res://third_party/kenney_mini_characters/character-male-a.glb"),
	preload("res://third_party/kenney_mini_characters/character-female-d.glb"),
]

var look: int = 0

var _squad: Squad
var _exit: Vector3 = Vector3.ZERO
var _hold: int = 0
var _free: bool = false
var _carried: bool = false
var _steer_way: PackedVector3Array = PackedVector3Array()
var _anim: AnimationPlayer


func setup(squad: Squad, exit_spot: Vector3, new_look: int) -> Civilian:
	_squad = squad
	_exit = exit_spot
	look = new_look
	return self


func _ready() -> void:
	var model: Node3D = MODELS[look % MODELS.size()].instantiate()
	model.scale = Vector3.ONE * SIZE
	add_child(model)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for loop: String in ["crouch", "sprint"]:
		_anim.get_animation(loop).loop_mode = Animation.LOOP_LINEAR
	_anim.play("crouch")


func is_waiting() -> bool:
	return not _free and not _carried


func pick_up() -> void:
	_carried = true
	_anim.play("fall")


func put_down(spot: Vector3) -> void:
	_carried = false
	global_position = Vector3(spot.x, 0.0, spot.z)
	_anim.play("crouch")


## Saiu vivo.
func rescue() -> void:
	rescued.emit()
	queue_free()


## Morreu com todo mundo, no impacto do Meteoro.
func die() -> void:
	_free = true
	set_physics_process(false)
	_anim.play("die")


func _physics_process(delta: float) -> void:
	if _carried:
		return
	if _free:
		_run_away(delta)
		return
	var near: bool = false
	for agent: AgentCube in _squad.standing():
		var to: Vector3 = agent.global_position - global_position
		near = near or Vector2(to.x, to.z).length() <= REACH
	_hold = _hold + 1 if near else 0
	if _hold >= FREE_FRAMES:
		_free = true
		_anim.play("sprint")
		if PathGrid.current:
			_steer_way = PathGrid.current.way(global_position, _exit)


func _run_away(delta: float) -> void:
	var goal: Vector3 = _steer_way[0] if not _steer_way.is_empty() else _exit
	var to: Vector3 = goal - global_position
	to.y = 0.0
	if to.length() < 0.3:
		if _steer_way.size() > 1:
			_steer_way = _steer_way.slice(1)
			return
		rescue()
		return
	global_position += to.normalized() * RUN_SPEED * delta
	# O modelo do Kenney olha para +Z.
	rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 0.3)
