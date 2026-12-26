class_name KillBeast
extends Node3D
## Quem mata, no palco. Os golpes usam a mesma animação do jogo, com preparo, contato e volta nos
## quadros da cena, e o corpo tem peso: amassa quando pousa e volta feito mola.

## Quadros do bote, do fim do preparo ao contato.
const SNAP: int = 5
const SPRING: float = 0.16
const BRAKE: float = 0.80
const TICK: float = 1.0 / 60.0

## A boca, com o corpo virado para a direita da tela.
var mouth: Vector3 = Vector3.ZERO
var size: float = 1.0
## Quanto a barriga já cresceu com o que comeu.
var bulk: float = 1.0

var _anim: AnimationPlayer
var _clip: StringName = &""
var _time: float = 0.0
var _pace: float = 1.0
## Quadros até o contato, e quantos dura a volta; preparo 0 = andando em laço.
var _windup: int = 0
var _left: int = 0
var _recover: int = 0
var _squash: float = 0.0
var _squash_speed: float = 0.0


## `room` é a altura e o comprimento máximos no palco.
func setup(scene: PackedScene, room: Vector2) -> KillBeast:
	var model: Node3D = scene.instantiate()
	add_child(model)
	_anim = model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_anim.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	var tall: float = 0.1
	var long: float = 0.1
	var front: float = 0.1
	for node: Node in model.find_children("*", "MeshInstance3D", true, false):
		var box: AABB = (node as MeshInstance3D).get_aabb()
		tall = maxf(tall, box.end.y)
		long = maxf(long, box.size.z)
		front = maxf(front, box.end.z)
	size = minf(room.x / tall, room.y / long)
	model.scale = Vector3.ONE * size
	model.rotation.y = PI * 0.5
	mouth = Vector3(front * 0.86, tall * 0.62, 0.0) * size
	loop(&"idle")
	return self


## Repete este clipe até segunda ordem.
func loop(clip: StringName, pace: float = 1.0) -> void:
	_windup = 0
	_pace = pace
	if not _anim.has_animation(clip):
		clip = &"idle"
	if _clip != clip:
		_time = 0.0
		_play(clip)


## Um golpe que encosta daqui a `windup` quadros e leva `recover` para voltar.
func swing(clip: StringName, windup: int, recover: int = 40) -> void:
	_windup = windup
	_left = windup
	_recover = recover
	_time = 0.0
	_play(clip if _anim.has_animation(clip) else &"idle")


## Amassa com o peso e volta sozinho.
func thump(power: float) -> void:
	_squash_speed += power


func mouth_at() -> Vector3:
	return position + basis * mouth


func step() -> void:
	_squash_speed = (_squash_speed - _squash * SPRING) * BRAKE
	_squash += _squash_speed
	var flat: float = clampf(_squash, -0.3, 0.55)
	scale = Vector3(1.0 + flat * 0.55, 1.0 - flat, 1.0 + flat * 0.55) * bulk
	var length: float = _anim.get_animation(_clip).length
	if _windup == 0:
		_time = fmod(_time + TICK * _pace, length)
	else:
		_left -= 1
		_time = _swing_time()
		if _left <= -_recover:
			loop(&"idle")
	_anim.seek(maxf(_time - TICK, 0.0))
	_anim.advance(TICK)


## O preparo desacelera até a tensão máxima; o bote é seco.
func _swing_time() -> float:
	if _left >= SNAP:
		var t: float = 1.0 - float(_left - SNAP) / maxf(_windup - SNAP, 1.0)
		return EnemyModel.READY * (1.0 - (1.0 - t) * (1.0 - t))
	if _left >= 0:
		return lerpf(EnemyModel.READY, EnemyModel.HIT, 1.0 - float(_left) / SNAP)
	return lerpf(EnemyModel.HIT, EnemyModel.END, minf(-_left / float(_recover), 1.0))


func _play(clip: StringName) -> void:
	_clip = clip
	_anim.play(clip, 0.1)
