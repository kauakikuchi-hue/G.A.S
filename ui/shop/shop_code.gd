class_name ShopCode
extends RefCounted
## A escolha na loja como um número só, escrito nos cinco comandos de trocar de agente. Assim ela
## viaja no online como qualquer comando e todas as máquinas compram no mesmo quadro.

const PER_PART: int = 15
const EXIT: int = 31


static func pack(part: int, index: int) -> int:
	return part * PER_PART + index + 1


## A parte da loja (x) e o cartão (y).
static func unpack(code: int) -> Vector2i:
	return Vector2i((code - 1) / PER_PART, (code - 1) % PER_PART)


## Os comandos que escrevem este número, um por bit.
static func actions(code: int) -> Array[StringName]:
	var found: Array[StringName] = []
	for i: int in ShopScreen.PICKS.size():
		if code & 1 << i:
			found.append(ShopScreen.PICKS[i])
	return found


## A escolha que chegou neste quadro; zero se não há, ou se é a mesma do quadro anterior.
static func read(pilot: Pilot) -> int:
	var code: int = 0
	for i: int in ShopScreen.PICKS.size():
		var action: StringName = ShopScreen.PICKS[i]
		if pilot.just_pressed(action):
			code |= 1 << i
		elif pilot.pressed(action):
			return 0
	return code
