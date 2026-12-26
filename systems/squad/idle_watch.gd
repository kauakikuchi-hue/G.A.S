class_name IdleWatch
extends RefCounted
## Há quanto tempo um jogador está numa luta sem fazer nada. Só andar não conta como agir.

const DATA: FightData = preload("res://data/fight.tres")

var _still: int = 0


func act() -> void:
	_still = 0


func tick(fighting: bool) -> void:
	_still = _still + 1 if fighting else 0


func is_idle() -> bool:
	return _still >= DATA.idle_frames
