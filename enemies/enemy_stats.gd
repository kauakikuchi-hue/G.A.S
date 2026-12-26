class_name EnemyStats
extends Resource
## Números de um inimigo. Valores reais em data/.

## O que muda quando o gás dos agentes o alcança.
enum Mutation { NONE, FRENZY, RICOCHET, SHELL, SECOND_SHOT, ROOTS }
## Como espera a vez de atacar: ronda, cerca, toma distância, segura a frente ou dá a volta.
enum Wait { CIRCLE, SURROUND, RUN_UP, SCREEN, FLANK }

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
## Quadros no chão até levantar; 0 = morre direto, sem precisar de quem o finalize.
@export var down_frames: int = 360
## Dos pés até o meio do tronco deitado, em metros; medido no modelo.
@export var lie_back: float = 0.0
## Altura do corpo deitado, contando cabeça e barriga, em metros; medida no modelo.
@export var lie_height: float = 0.6
## Fração da vida com que levanta.
@export var rise_health: float = 0.5
## Finaliza agente caído (ver data/execution.tres).
@export var executes: bool = false
## Dinheiro que solta ao ser finalizado.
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
## O que faz enquanto a equipe já está ocupada com outros.
@export var wait: Wait = Wait.CIRCLE
## Anda pela sala antes de perceber alguém, e leva um susto antes de reagir.
@export var wanders: bool = false
## Mutação pelo gás deste papel.
@export var mutation: Mutation = Mutation.NONE
@export_group("Corpo")
## Modelo animado; vazio mostra o cubo.
@export var model: PackedScene
@export var model_scale: float = 1.0
## Os jeitos de andar deste corpo; o jogo escolhe pela velocidade.
@export var gaits: Array[GaitData] = []
## Animação de quem está parado.
@export var model_idle: StringName = &"idle"
## Escurece a pele: os monstros são sombrios, e o brilho fica para os efeitos.
@export var model_tint: Color = Color(0.66, 0.635, 0.65)
## De onde sai o tiro: o osso, e o lugar no corpo em repouso, na escala 1. Vazio = o tronco.
@export var muzzle_bone: String = ""
@export var muzzle: Vector3 = Vector3.ZERO
## Animação de todo golpe; vazio escolhe pelo formato do ataque.
@export var model_strike: StringName = &""
