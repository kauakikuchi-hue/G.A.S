class_name ShopRow
extends RefCounted
## Um cartão da grade de compras: o que é, o que faz e se dá para levar agora.

## À venda, caro demais agora, já é seu, ou ainda não pode.
enum Look { SALE, DEAR, OWNED, LOCKED }

const RESTOCK_IMAGE: StringName = &"restock"

var title: String = ""
## O que muda, em uma linha.
var effect: String = ""
## Quanto dá exatamente, quando o efeito não diz.
var gain: String = ""
## Preço, "comprado", "vestir"...
var state: String = ""
## O que o botão de confirmar diz.
var verb: String = "COMPRAR"
var can_buy: bool = false
## Só falta dinheiro, ou ponto.
var is_dear: bool = false
## Já é de quem compra.
var is_owned: bool = false
## A figura do cartão (ui/shop/cards).
var image: StringName = &""
## Nível que este cartão dá, e quantos existem; zero = não tem nível.
var level: int = 0
var levels: int = 0
## O que o barman mostra em cima do balcão, e se já saiu de lá.
var prop: StringName = &""
var is_gone: bool = false
## Não é mercadoria: troca tudo o que está à venda.
var restocks: bool = false


static func make(
	new_title: String, new_effect: String, new_state: String, useful: bool, pays: bool
) -> ShopRow:
	var row: ShopRow = ShopRow.new()
	row.title = new_title
	row.effect = new_effect
	row.state = new_state
	row.can_buy = useful and pays
	row.is_dear = useful and not pays
	return row


func with_prop(which: StringName, gone: bool = false) -> ShopRow:
	prop = which
	image = which
	is_gone = gone
	is_owned = gone
	return self


func look() -> Look:
	if is_owned:
		return Look.OWNED
	if can_buy:
		return Look.SALE
	return Look.DEAR if is_dear else Look.LOCKED


## O cartão que paga para o barman trocar a mercadoria.
static func fresh(price: int, has_more: bool, pays: bool) -> ShopRow:
	var row: ShopRow = make(
		"Ver outras coisas",
		"Ele guarda tudo e tira outras da estante",
		"$ %d" % price if has_more else "é só isso",
		has_more,
		pays
	)
	row.restocks = true
	row.image = RESTOCK_IMAGE
	row.prop = RESTOCK_IMAGE
	row.verb = "TROCAR"
	return row
