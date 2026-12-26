class_name EnemyMutation
extends Node
## Mutação de um inimigo pelo gás: ruge, se deforma e, se ninguém cortar, muda de vez.
## Na primeira da sala, o jogo para e a câmera mostra.

signal finished

const DATA: MutationData = preload("res://data/mutation.tres")
const GROUP: StringName = &"mutation"

## Rugido do mini-chefe: ninguém corta, e a câmera sempre mostra.
var unstoppable: bool = false

var _roar_left: int = 0
var _focus_left: int = 0
var _mutated: bool = false
var _camera: IsoCamera
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _enemy: EnemyCube = get_parent() as EnemyCube


## Rugindo ou já mudados, vivos, na sala.
static func alive_in(tree: SceneTree) -> int:
	var total: int = 0
	for node: Node in tree.get_nodes_in_group(GROUP):
		var one: EnemyMutation = node as EnemyMutation
		if one._enemy.stats.mutation == EnemyStats.Mutation.NONE:
			continue
		if one._enemy.is_alive() and (one.is_roaring() or one.is_mutated()):
			total += 1
	return total


func _ready() -> void:
	add_to_group(GROUP)
	# Continua com o jogo parado, para mostrar o rugido.
	process_mode = Node.PROCESS_MODE_ALWAYS
	Sfx.dress(_sfx, &"roar", -3.0)
	add_child(_sfx)


## Com a sala destruída no meio do foco, o jogo não pode ficar parado.
func _exit_tree() -> void:
	_end_focus()


func is_roaring() -> bool:
	return _roar_left > 0


func is_mutated() -> bool:
	return _mutated


## O gás só pega quem está de pé, já brotou e ainda não mudou.
func can_begin() -> bool:
	if not _enemy.is_alive() or _enemy.spawn_progress() < 1.0:
		return false
	if _enemy.stats.mutation == EnemyStats.Mutation.NONE:
		return false
	return not is_roaring() and not is_mutated()


func begin() -> void:
	_roar_left = DATA.roar_frames
	_sfx.play()
	GasFx.ring(_enemy.get_parent(), _enemy.global_position, 2.5)
	_camera = get_viewport().get_camera_3d() as IsoCamera
	# No online o jogo não para: bastam o som e o brilho.
	if _camera and not Online.on() and (unstoppable or not _camera.focus_used):
		_camera.focus_on(_enemy)
		_focus_left = DATA.focus_frames
		get_tree().paused = true


## Golpe pesado ou queda: não muda.
func cancel() -> void:
	if not is_roaring() or unstoppable:
		return
	_roar_left = 0
	_sfx.stop()


## A janela para cortar só corre com o jogo andando.
func _physics_process(_delta: float) -> void:
	if not is_roaring():
		return
	var shake: float = sin(SimClock.now() * 1.3)
	var grown: float = 1.0 - 0.5 * float(_roar_left) / DATA.roar_frames
	_enemy.set_pose(Vector3(1.0 + 0.16 * shake, 1.0 + 0.3 * grown, 1.0 - 0.16 * shake))
	if _focus_left > 0:
		_focus_left -= 1
		if _focus_left == 0:
			_end_focus()
		return
	if get_tree().paused:
		return
	_roar_left -= 1
	if _roar_left == 0:
		_mutated = true
		GasFx.ring(_enemy.get_parent(), _enemy.global_position, 3.0)
		finished.emit()


func _end_focus() -> void:
	if is_instance_valid(_camera) and _camera.is_focused():
		_camera.end_focus()
		get_tree().paused = false
	_camera = null
	_focus_left = 0
