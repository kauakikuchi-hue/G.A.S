class_name Posture
extends RefCounted
## Postura do mini-chefe: enche com golpes pesados e pelas costas; cheia, ele cai de joelhos.

var full: float = 100.0
## Quanto esvazia por quadro, depois de um tempo sem apanhar.
var drain: float = 0.1
var wait_frames: int = 120

var _value: float = 0.0
var _wait: int = 0


func _init(amount: float, drain_per_second: float) -> void:
	full = amount
	drain = drain_per_second / 60.0


## Verdadeiro quando quebra; a barra volta a zero.
func add(amount: float) -> bool:
	if amount <= 0.0:
		return false
	_value += amount
	_wait = wait_frames
	if _value < full:
		return false
	_value = 0.0
	return true


func tick() -> void:
	if _wait > 0:
		_wait -= 1
	else:
		_value = maxf(_value - drain, 0.0)


func ratio() -> float:
	return _value / full
