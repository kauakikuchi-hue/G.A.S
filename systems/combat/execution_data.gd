class_name ExecutionData
extends Resource
## Números do mutante que finaliza um agente caído. Valores reais em data/execution.tres.

## Quadros no chão antes de alguém poder vir.
@export var grace_frames: int = 240
## Até onde um mutante percebe o caído.
@export var range: float = 10.0
## Distância do corpo em que ele começa.
@export var reach: float = 1.3
@export var frames: int = 90
## Espera de quem foi interrompido.
@export var rest_frames: int = 300
## Se não chega ao corpo neste tempo, desiste.
@export var walk_frames: int = 360
