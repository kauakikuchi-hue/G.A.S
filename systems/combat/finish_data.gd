class_name FinishData
extends Resource
## Números da finalização, iguais para todas as animações compradas. Valores reais em data/.

## Metros da borda do corpo caído até o agente.
@export var reach: float = 2.0
## Abertura em volta da mira.
@export var cone_deg: float = 120.0
@export var frames: int = 42
## Quadro em que o golpe chega e o mutante morre.
@export var impact_frame: int = 26
## Quadros protegido depois de terminar.
@export var guard_after: int = 10
## Mutantes comuns nesta distância são empurrados no impacto.
@export var push_radius: float = 2.5
@export var push_speed: float = 7.0
@export var push_frames: int = 20
@export var shake: float = 0.5
@export var hitstop: int = 8
