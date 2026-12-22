class_name FloorRoom
extends RefCounted
## Uma sala dentro do plano do andar.

enum Kind { START, EXIT, ROOM, HALL }

var cell: Vector2i = Vector2i.ZERO
var kind: Kind = Kind.ROOM
var layout: PackedStringArray = []
## Portas até o elevador de entrada, contadas pelo caminho.
var depth: int = 0
var on_main: bool = false
## O que há de especial: &"marks", &"radio", &"bodies", &"station", &"wounded", &"dark", &"key".
var feature: StringName = &""
