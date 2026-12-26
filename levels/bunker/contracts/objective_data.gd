class_name ObjectiveData
extends Resource
## Os números da testemunha e do tonel.

@export_group("Testemunha")
@export var witness_life: float = 160.0
@export var witness_speed: float = 5.4
## Ela para a esta distância de quem segue, e só volta a andar passando da segunda.
@export var witness_near: float = 1.9
@export var witness_far: float = 2.8
## Mais longe que isto, ela corre.
@export var witness_run: float = 5.0
@export_group("Tonel")
## Quanto da velocidade sobra para quem carrega.
@export var barrel_speed: float = 0.55
