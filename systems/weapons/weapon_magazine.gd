class_name WeaponMagazine
extends RefCounted
## Pente de uma arma: balas e recarga, em quadros de física. Sem nada visual.

enum Event { NONE, ROUND_IN, DONE }

var data: WeaponData
var rounds: int = 0

var _reload_left: int = 0


func _init(weapon: WeaponData) -> void:
	data = weapon
	rounds = weapon.magazine_size


func is_empty() -> bool:
	return rounds <= 0


func is_full() -> bool:
	return rounds >= data.magazine_size


func is_reloading() -> bool:
	return _reload_left > 0


## Se o tiro sai agora. Na arma de bala em bala, basta ter uma no pente.
func can_fire() -> bool:
	return not is_empty() and (not is_reloading() or data.reloads_per_round)


## Gasta uma bala e interrompe a recarga de bala em bala.
func spend() -> bool:
	if not can_fire():
		return false
	interrupt()
	rounds -= 1
	return true


func start_reload() -> bool:
	if is_reloading() or is_full():
		return false
	_reload_left = data.reload_frames
	return true


## Para a recarga. O pente inteiro perde o progresso; bala em bala mantém as que entraram.
func interrupt() -> void:
	_reload_left = 0


func refill() -> void:
	interrupt()
	rounds = data.magazine_size


## Avança um quadro e diz se entrou uma bala ou se a recarga terminou.
func tick() -> Event:
	if not is_reloading():
		return Event.NONE
	_reload_left -= 1
	if _reload_left > 0:
		return Event.NONE
	if not data.reloads_per_round:
		rounds = data.magazine_size
		return Event.DONE
	rounds += 1
	if is_full():
		return Event.DONE
	_reload_left = data.reload_frames
	return Event.ROUND_IN


## Progresso da recarga inteira, de 0 a 1.
func progress() -> float:
	if not is_reloading():
		return 0.0
	var step: float = 1.0 - float(_reload_left) / data.reload_frames
	if not data.reloads_per_round:
		return step
	return (rounds + step) / data.magazine_size
