class_name SelectCode
extends RefCounted
## O que cada um faz na seleção, como um número só. Viaja no online do mesmo jeito que a escolha da
## loja (`ShopCode`): escrito nos cinco comandos de trocar de agente.

const UNDO: int = 11
const EXIT: int = ShopCode.EXIT


## Passar para este número.
static func point(number: int) -> int:
	return number


## Ir com este número. Leva o número junto: vale mesmo que a passada anterior tenha se perdido.
static func confirm(number: int) -> int:
	return Squad.SIZE + number


static func is_confirm(code: int) -> bool:
	return code > Squad.SIZE and code <= Squad.SIZE * 2


## O número de que a ordem fala; zero se ela não fala de nenhum.
static func number_of(code: int) -> int:
	if code < 1 or code > Squad.SIZE * 2:
		return 0
	return (code - 1) % Squad.SIZE + 1
