class_name BrainData
extends Resource
## Quão bem os aliados de IA jogam. Valores reais em data/brain.tres.

## Chance de esquivar de cada golpe que vai acertar.
@export var dodge_chance: float = 0.6
## Quadros antes do golpe em que a esquiva sai.
@export var dodge_lead: int = 5
## Quadros antes do golpe em que o aliado percebe o perigo.
@export var notice_frames: int = 28
## Erro máximo da mira, em graus.
@export var aim_error_deg: float = 6.0
## Espera entre tiros (ou rajadas), em quadros.
@export var pause_min: int = 25
@export var pause_max: int = 60
## Quadros de rajada da arma automática.
@export var burst_frames: int = 30
## Distância máxima de quem ele acompanha.
@export var leash: float = 8.0
@export var follow_radius: float = 2.6
