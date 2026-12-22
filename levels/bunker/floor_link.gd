class_name FloorLink
extends RefCounted
## Porta entre duas salas vizinhas.

enum Kind {
	OPEN,
	## Fechada até a equipe achar a chave ou invadir o painel.
	LOCKED,
	## Só abre pelo lado mais fundo, e daí em diante encurta a volta.
	SHORTCUT,
}

var from: Vector2i = Vector2i.ZERO
## Sempre a sala mais funda das duas.
var to: Vector2i = Vector2i.ZERO
var kind: Kind = Kind.OPEN


func joins(cell: Vector2i) -> bool:
	return cell == from or cell == to


func other(cell: Vector2i) -> Vector2i:
	return to if cell == from else from
