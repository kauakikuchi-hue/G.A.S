class_name BodySway
extends RefCounted
## O peso de um corpo, por cima da animação: ele se deita para onde acelera e para dentro da curva,
## passa do ponto ao frear, balança e leva o tranco na direção do golpe. Só aparência.

## Quanto a velocidade lembrada alcança a de verdade a cada quadro.
const CATCH_UP: float = 0.15
## Radianos de inclinação por metro por segundo de diferença.
const LEAN: float = 0.055
const LIMIT: float = 0.3
const PULL: float = 0.16
const BRAKE: float = 0.75
## A cabeça é grande e chega depois.
const HEAD_PULL: float = 0.09
const HEAD_BRAKE: float = 0.8
const HEAD_LAG: float = 0.9

## Quanto este corpo se deixa levar: 1 é um agente, perto de 0 é uma montanha.
var give: float = 1.0

var _seen: Vector3 = Vector3.ZERO
## Para onde o alto do corpo pende, no chão do mundo.
var _tilt: Vector2 = Vector2.ZERO
var _speed: Vector2 = Vector2.ZERO
var _head: Vector2 = Vector2.ZERO
var _head_speed: Vector2 = Vector2.ZERO


func _init(new_give: float = 1.0) -> void:
	give = new_give


## Tranco para este lado.
func kick(way: Vector3, power: float) -> void:
	_speed += Vector2(way.x, way.z).limit_length(1.0) * power * give


func step(velocity: Vector3) -> void:
	_seen = _seen.lerp(velocity, CATCH_UP)
	var push: Vector3 = (velocity - _seen) * LEAN * give
	var goal: Vector2 = Vector2(push.x, push.z).limit_length(LIMIT * give)
	_speed = (_speed + (goal - _tilt) * PULL) * BRAKE
	_tilt = (_tilt + _speed).limit_length(LIMIT)
	_head_speed = (_head_speed + (_tilt - _head) * HEAD_PULL) * HEAD_BRAKE
	_head += _head_speed


func amount() -> Vector2:
	return _tilt


## A inclinação em volta dos pés, vista por quem está virado para `facing`.
func body(facing: Basis) -> Basis:
	return Basis(_turn(_tilt, facing))


## Quanto a cabeça ainda está atrasada em relação ao corpo.
func head(facing: Basis) -> Quaternion:
	return _turn((_head - _tilt) * HEAD_LAG, facing)


func _turn(lean: Vector2, facing: Basis) -> Quaternion:
	var way: Vector3 = facing.inverse() * Vector3(lean.x, 0.0, lean.y)
	if way.length() < 0.0005:
		return Quaternion.IDENTITY
	return Quaternion(Vector3.UP.cross(way).normalized(), way.length())
