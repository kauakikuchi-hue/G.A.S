class_name GradeData
extends Resource
## Um grau de equipe: que missão ele recebe e o que pede para subir.

@export var letter: String = "F"
## Quantas ondas da tabela a missão pula (missão mais forte).
@export var wave_offset: int = 0
## Dinheiro por vencer a missão.
@export var reward: int = 0
## Grau seguinte; vazio = ainda não dá para subir daqui.
@export var next_letter: String = ""
## Se só sobe quem vence sem nenhuma baixa.
@export var needs_no_casualties: bool = false


## Grau depois de uma missão.
func after_mission(won: bool, casualties: int) -> String:
	if not won or next_letter.is_empty():
		return letter
	if needs_no_casualties and casualties > 0:
		return letter
	return next_letter


## O que falta para subir, em uma linha. Vazio se não há para onde.
func goal() -> String:
	if next_letter.is_empty():
		return ""
	var how: String = "vencer sem baixas" if needs_no_casualties else "vencer"
	return "%s: equipe %s" % [how, next_letter]
