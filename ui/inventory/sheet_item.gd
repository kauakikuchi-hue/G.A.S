class_name SheetItem
extends RefCounted
## Uma coisa do inventário: o que é, o que faz e quanto dá. Só dados; quem desenha é a bancada.

var title: String = ""
## O que muda, em uma linha.
var effect: String = ""
## O número que importa, grande à direita.
var gain: String = ""
## O mesmo número curto, para caber na linha do atributo.
var short: String = ""
## Falso = o agente não tem: aparece só o contorno em fita.
var has: bool = true
var level: int = 0
## Zero = não tem nível.
var levels: int = 0
## A ação do jogador que usa isto; vazio = não se usa por tecla.
var action: StringName = &""
## A figura (ui/shop/cards).
var image: StringName = &""


static func make(new_title: String, new_effect: String, new_gain: String = "") -> SheetItem:
	var item: SheetItem = SheetItem.new()
	item.title = new_title
	item.effect = new_effect
	item.gain = new_gain
	return item


func pictured(which: StringName) -> SheetItem:
	image = which
	return self


func missing() -> SheetItem:
	has = false
	return self


func used_by(new_action: StringName) -> SheetItem:
	action = new_action
	return self
