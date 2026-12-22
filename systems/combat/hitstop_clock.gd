class_name HitstopClock
extends RefCounted
## Relógio de hitstop de um personagem, em quadros de física (60 por segundo fixos).
## Congela só quem bate e quem apanha, nunca o tempo do jogo inteiro (regra de co-op).

var _frames_left: int = 0


## Congela por N quadros; se já estava congelado, fica com o maior.
func add_frames(frames: int) -> void:
	_frames_left = maxi(_frames_left, frames)


func is_frozen() -> bool:
	return _frames_left > 0


## Avança um quadro de física. Devolve true se o personagem fica congelado neste quadro.
func tick() -> bool:
	if _frames_left <= 0:
		return false
	_frames_left -= 1
	return true
