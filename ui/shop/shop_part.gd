class_name ShopPart
extends RefCounted
## Uma parte da tela de compras: o que ela mostra e a regra de escolher.

## Nome da parte, no alto da tela.
var title: String = ""
## Devolve Array[ShopRow].
var rows: Callable
## Recebe o lugar do cartão e diz se deu certo.
var choose: Callable
## O que dá para gastar aqui, já escrito: "$ 40", "2 pontos". Sem ela, nada aparece.
var purse: Callable
## O som de quando dá certo.
var sound: StringName = &"buy"
var volume_db: float = -5.0
## Em vez de cartões, abrir esta parte sai da loja e abre outra tela.
var door: Callable
var columns: int = 3
## Fileiras que cabem na tela; poucas fileiras, cartões maiores.
var lines: int = 2


static func make(
	new_title: String, new_rows: Callable, new_choose: Callable, new_purse: Callable = Callable()
) -> ShopPart:
	var part: ShopPart = ShopPart.new()
	part.title = new_title
	part.rows = new_rows
	part.choose = new_choose
	part.purse = new_purse
	return part


static func leading(new_title: String, new_door: Callable) -> ShopPart:
	var part: ShopPart = ShopPart.new()
	part.title = new_title
	part.door = new_door
	return part


func shaped(new_columns: int, new_lines: int) -> ShopPart:
	columns = new_columns
	lines = new_lines
	return self


func with_sound(which: StringName, how_loud: float) -> ShopPart:
	sound = which
	volume_db = how_loud
	return self


func list() -> Array[ShopRow]:
	return rows.call()


func purse_text() -> String:
	return purse.call() if purse.is_valid() else ""
