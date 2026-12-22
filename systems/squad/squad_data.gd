class_name SquadData
extends Resource
## Números de cair e levantar. Valores reais em data/squad.tres.

## Quadros para salvar quem cai pela primeira vez; cada queda corta pela metade.
@export var first_window_frames: int = 3600
@export var min_window_frames: int = 180
## Quadros que o 5 precisa ficar perto para levantar alguém.
@export var revive_frames: int = 120
@export var revive_radius: float = 1.7
## Parte da vida máxima com que o agente levanta.
@export var revive_health: float = 0.4
## Atenção que o 5 chama (o jogador vale 1).
@export var medic_aggro: float = 0.45
