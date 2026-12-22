class_name Wallet
extends RefCounted
## Dinheiro do agente.

var money: int = 0


func add(amount: int) -> void:
	money += maxi(amount, 0)


func spend(price: int) -> bool:
	if price > money:
		return false
	money -= price
	return true


## O que passa para o próximo recruta.
func inherit(fraction: float) -> void:
	money = floori(money * fraction)
