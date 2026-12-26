class_name CardGrid
extends RefCounted
## Andar pelos cartões em duas direções. Só a conta: quem desenha e escolhe é a tela.

## Saiu por cima da primeira fileira, ou por baixo da última.
const ABOVE: int = -1
const BELOW: int = -2


## Para onde vai quem está no cartão `at` e anda para `turn`. Para os lados, para na ponta da
## fileira; para baixo, numa fileira incompleta, cai no último cartão.
static func step(at: int, turn: Vector2i, count: int, columns: int) -> int:
	if turn.x != 0:
		var side: int = at + signi(turn.x)
		var same_row: bool = side >= 0 and side < count and side / columns == at / columns
		return side if same_row else at
	if turn.y < 0:
		return at - columns if at >= columns else ABOVE
	if turn.y > 0:
		if at + columns < count:
			return at + columns
		return count - 1 if at / columns < (count - 1) / columns else BELOW
	return at


## Fileiras que estes cartões ocupam.
static func rows_of(count: int, columns: int) -> int:
	return ceili(float(count) / columns)
