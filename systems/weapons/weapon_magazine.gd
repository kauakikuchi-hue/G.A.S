class_name WeaponMagazine
extends RefCounted
## Pente de uma arma: balas, reserva e recarga, em quadros de física. Sem nada visual.

enum Event { NONE, ROUND_IN, DONE }

var data: WeaponData
var rounds: int = 0
## Balas fora do pente; -1 = sem limite.
var reserve: int = -1
## Fração do tempo normal de recarga (melhoria da loja).
var reload_time: float = 1.0

var _reload_left: int = 0


func _init(weapon: WeaponData) -> void:
	data = weapon
	rounds = weapon.magazine_size
	reserve = weapon.reserve_size


func is_empty() -> bool:
	return rounds <= 0


func has_reserve() -> bool:
	return reserve != 0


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
	if is_reloading() or is_full() or not has_reserve():
		return false
	_reload_left = reload_frames()
	return true


## Para a recarga. O pente inteiro perde o progresso; bala em bala mantém as que entraram.
func interrupt() -> void:
	_reload_left = 0


func refill() -> void:
	interrupt()
	rounds = data.magazine_size
	reserve = data.reserve_size


## Avança um quadro e diz se entrou uma bala ou se a recarga terminou.
func tick() -> Event:
	if not is_reloading():
		return Event.NONE
	_reload_left -= 1
	if _reload_left > 0:
		return Event.NONE
	if not data.reloads_per_round:
		_load(data.magazine_size - rounds)
		return Event.DONE
	_load(1)
	if is_full() or not has_reserve():
		return Event.DONE
	_reload_left = reload_frames()
	return Event.ROUND_IN


## Progresso da recarga inteira, de 0 a 1.
func progress() -> float:
	if not is_reloading():
		return 0.0
	var step: float = 1.0 - float(_reload_left) / reload_frames()
	if not data.reloads_per_round:
		return step
	return (rounds + step) / data.magazine_size


## Quadros de uma recarga, ou de uma bala na arma de bala em bala.
func reload_frames() -> int:
	return maxi(roundi(data.reload_frames * reload_time), 1)


## Passa balas da reserva para o pente.
func _load(wanted: int) -> void:
	var taken: int = wanted if reserve < 0 else mini(wanted, reserve)
	rounds += taken
	if reserve > 0:
		reserve -= taken
