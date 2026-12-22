class_name AgentStats
extends Resource
## Números de movimento do agente. Valores reais ficam em data/.

## Velocidade máxima andando, em metros por segundo.
@export var move_speed: float = 5.0
## Quão rápido chega na velocidade máxima (m/s²).
@export var acceleration: float = 40.0
## Quão rápido para quando solta o comando (m/s²).
@export var deceleration: float = 60.0
## Quão rápido o corpo vira para a direção do movimento (maior = mais seco).
@export var turn_sharpness: float = 18.0
## Vida máxima.
@export var max_health: float = 100.0
## Quadros caído até voltar (só no protótipo).
@export var respawn_frames: int = 90
## Atenção que um aliado parado chama (o jogador vale 1).
@export var ally_aggro: float = 0.35
## Velocidade do coice ao atirar, em m/s.
@export var shot_recoil: float = 3.0
## Quantos inimigos podem dar golpe comum, sem marca, ao mesmo tempo neste agente.
@export var max_attackers: int = 2
## Parte do dinheiro que passa para o próximo recruta.
@export var money_kept: float = 0.5
