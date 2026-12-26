class_name ShopStage
extends Node3D
## O que aparece do lado livre da tela de compras. A tela avisa o que houve e cada palco mostra do
## seu jeito: o balcão com o barman, ou o próprio agente. Só enfeite, nenhuma regra mora aqui.


func open() -> void:
	pass


## O cartão escolhido agora.
func pick(_row: ShopRow) -> void:
	pass


func hand_over() -> void:
	pass


func refuse() -> void:
	pass


## Tudo o que estava à venda mudou.
func restock() -> void:
	pass


func close() -> void:
	pass


## Se há quem fale, e de onde sai o balão.
func speaks() -> bool:
	return false


func mouth() -> Vector3:
	return global_position
