class_name BaseRoutineData
extends Resource
## O que vale para todos os acontecimentos da folga juntos. Valores em data/base_routine.tres.

@export var is_on: bool = true
## Segundos de sossego quando a equipe chega na base, antes do primeiro sorteio.
@export var quiet_seconds_on_arrival: float = 8.0
## Quantos acontecimentos podem correr ao mesmo tempo.
@export var max_at_once: int = 3
@export_group("Lugares vagos")
## Quantos agentes podem estar fora do lugar ao mesmo tempo: quem foi embora e quem saiu da sala.
@export var max_people_out: int = 4
## Quem vai embora deixa o lugar vago por este tempo, em segundos, sorteado entre os dois.
@export var empty_seat_seconds: Vector2 = Vector2(15.0, 45.0)
@export_group("Faxina")
## Segundos entre alguém passar mal e o colega levantar para buscar o esfregão.
@export var clean_after_seconds: float = 6.0
@export_group("Passo")
## Metros por segundo.
@export var walk_speed: float = 0.95
@export var drunk_speed: float = 0.62
