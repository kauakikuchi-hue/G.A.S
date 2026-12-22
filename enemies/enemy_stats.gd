class_name EnemyStats
extends Resource
## Números de um inimigo. Valores reais em data/.

@export var max_health: float = 50.0
@export var move_speed: float = 2.8
@export var acceleration: float = 25.0
## Distância em que percebe um agente, em metros.
@export var sight: float = 9.0
## Distância em que para e começa o golpe.
@export var attack_distance: float = 1.9
## Quão à frente do corpo fica o centro da área do golpe.
@export var area_offset: float = 1.2
## Quadros até voltar depois de cair (só no protótipo).
@export var respawn_frames: int = 150
