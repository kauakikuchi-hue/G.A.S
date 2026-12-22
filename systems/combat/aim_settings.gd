class_name AimSettings
extends Resource
## Números da mira automática e do laser. Valores reais em data/aim.tres.

## Alcance da mira automática, em metros.
@export var assist_range: float = 10.0
## Quantos metros "a mais" vale um alvo nas costas, para preferir quem está à frente.
@export var angle_bias: float = 5.0
## Fração da velocidade de andar enquanto mira.
@export var aim_move_multiplier: float = 0.5
## Espessura do laser, em metros.
@export var laser_width: float = 0.035
## Espessura do laser com um aliado na linha.
@export var laser_warn_width: float = 0.08
