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

## Quantas missões seguidas cumprindo a exigência.
@export var needs_streak: int = 1
## Reféns que precisam sair com vida na luta final.
@export var needs_saved: int = 0
## Quedas que a equipe pode ter na missão; -1 = tanto faz.
@export var max_falls: int = -1
## Vida dos inimigos comuns neste grau.
@export var enemy_power: float = 1.0
## Quanto do dano a equipe sofre neste grau.
@export var damage_taken: float = 1.0
## Quantos mutantes golpeiam a equipe ao mesmo tempo.
@export var strikers: int = 3


## Se a missão cumpriu o que o grau pede.
func passed(won: bool, casualties: int, falls: int = 0, saved: int = 0) -> bool:
	if not won or (needs_no_casualties and casualties > 0):
		return false
	return saved >= needs_saved and (max_falls < 0 or falls <= max_falls)


## Grau depois de uma missão. `streak` conta esta, se ela cumpriu a exigência.
func after_mission(did_pass: bool, streak: int = 1) -> String:
	if not did_pass or next_letter.is_empty() or streak < needs_streak:
		return letter
	return next_letter


## O que falta para subir, em uma linha. Vazio se não há para onde.
func goal(streak: int = 0) -> String:
	if next_letter.is_empty():
		return ""
	var parts: PackedStringArray = ["vencer sem baixas" if needs_no_casualties else "vencer"]
	if needs_saved > 0:
		parts.append("%d reféns salvos" % needs_saved)
	if max_falls >= 0:
		parts.append("até %d quedas" % max_falls)
	if needs_streak > 1:
		parts.append("%d de %d seguidas" % [streak, needs_streak])
	return "%s: equipe %s" % [", ".join(parts), next_letter]
