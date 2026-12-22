class_name DodgeData
extends Resource
## Números da esquiva, em quadros de física. Valores reais em data/dodge.tres.

@export var frames: int = 13
## Velocidade no início, em m/s; cai até a metade no fim.
@export var speed: float = 16.0
## Quadros sem levar dano, a partir do começo.
@export var invulnerable_frames: int = 12
## Espera depois da esquiva até poder usar outra.
@export var cooldown_frames: int = 22
