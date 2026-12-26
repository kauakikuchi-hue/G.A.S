class_name FloorRoom
extends RefCounted
## Uma sala dentro do plano do andar.

enum Kind { START, EXIT, ROOM, HALL }
## O que limpar a sala paga na hora, na ordem de `DoorSign.Kind`.
enum Prize { NONE, MONEY, HEAL, GAS }

var cell: Vector2i = Vector2i.ZERO
var kind: Kind = Kind.ROOM
var layout: PackedStringArray = []
## Qual das plantas deste tipo de sala é a dela, antes de girar.
var number: int = 0
## Portas até o elevador de entrada, contadas pelo caminho.
var depth: int = 0
var on_main: bool = false
## O que há de especial: &"marks", &"radio", &"bodies", &"station", &"wounded", &"dark", &"key".
var feature: StringName = &""
## Volta a NONE depois de entregue.
var prize: Prize = Prize.NONE
