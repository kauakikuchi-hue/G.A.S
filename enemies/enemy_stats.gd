class_name EnemyStats
extends Resource
## Números de um inimigo. Valores reais em data/.

## O que muda quando o gás dos agentes o alcança.
enum Mutation { NONE, FRENZY, RICOCHET, SHELL, SECOND_SHOT, ROOTS }

@export var max_health: float = 40.0
@export var move_speed: float = 3.6
@export var acceleration: float = 25.0
## Distância em que percebe um agente, em metros.
@export var sight: float = 40.0
## Distância em que para e começa o golpe.
@export var attack_distance: float = 1.9
## Quão à frente do corpo fica o centro da área do golpe (só no golpe em círculo).
@export var area_offset: float = 1.2
## Se o golpe pesado interrompe o ataque deste inimigo.
@export var staggerable: bool = true
## Quadros atordoado depois de um golpe pesado.
@export var stagger_frames: int = 35
## Fração do empurrão que ele sente (corpo pesado = menor).
@export var knockback_taken: float = 1.0
@export var body_size: Vector3 = Vector3(1.0, 1.2, 1.0)
@export var body_color: Color = Color(0.78, 0.74, 0.66, 1.0)
## Dinheiro que solta ao cair.
@export var money: int = 8
## Velocidade de giro, em graus por segundo; 0 = vira na hora.
@export var turn_deg: float = 0.0
## Abertura do bloqueio de tiros à frente, em graus; 0 = sem bloqueio.
@export var guard_deg: float = 0.0
## Distância que o atirador tenta manter do alvo.
@export var keep_distance: float = 0.0
## Quadros em que o atirador só se move, entre um tiro e outro.
@export var rest_frames: int = 0
## Quadros que o controlador segura um agente preso.
@export var hold_frames: int = 0
## Mutação pelo gás deste papel.
@export var mutation: Mutation = Mutation.NONE
