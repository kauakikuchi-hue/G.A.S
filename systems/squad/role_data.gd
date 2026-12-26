class_name RoleData
extends Resource
## O papel fixo de um número da equipe, como aparece no armário. Valores em data/role_*.tres.

const FILE: String = "res://data/role_%d.tres"

@export var number: int = 1
@export var display_name: String = ""
## O que só ele faz, em uma linha.
@export var effect: String = ""
## A figura do cartão.
@export var image: StringName = &""


static func of_number(which: int) -> RoleData:
	return load(FILE % which) as RoleData
