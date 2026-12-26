class_name HeroData
extends Resource
## Números de um herói licenciado. Valores reais em data/hero_*.tres.

@export var display_name: String = ""
## Uma linha para quem escolhe.
@export var pitch: String = ""
@export var script_path: GDScript
@export var model: PackedScene
@export var model_scale: float = 2.0
## Velocidade da corrida da animação, em metros por segundo na escala 1.
@export var model_step: float = 1.0
## A mesma medida, correndo com alguém no colo.
@export var haul_step: float = 1.0
@export var color: Color = Color.WHITE
@export var accent: Color = Color.WHITE
## Só dá para chamar a partir deste grau; vazio = desde o começo.
@export var unlock_letter: String = ""
## Quanto ele paga para a equipe assinar que foi ele.
@export var credit_bonus: int = 0

@export_group("Combate")
@export var strike: AttackData
@export var speed: float = 9.0
## Quadros da chamada até ele chegar.
@export var arrive_frames: int = 2700
## Quadros entre um ataque comum e outro.
@export var strike_wait: int = 200

@export_group("Shark")
@export var swim_frames: int = 76
@export var leap_frames: int = 44
@export var leaps_to_bite: int = 5
@export var bite_frames: int = 240
@export var bite_wait: int = 900

@export_group("Quickstep")
@export var save_wait: int = 600
## Quantos quadros antes do golpe ele ainda age.
@export var save_margin: int = 14
@export var carry_speed: float = 17.0
## Quantos ele acerta com o mundo lento, de quantos em quantos quadros, e por quanto tempo.
@export var blitz_targets: int = 5
@export var blitz_gap: int = 9
@export var slow_frames: int = 150
@export var slow_wait: int = 900

@export_group("Meteoro")
## Da volta da órbita até o chão.
@export var fall_frames: int = 132
## Altura de onde ele entra na tela e o raio da bola de fogo no alto e no chão, em metros.
@export var fall_height: float = 26.0
@export var ball_radius: Vector2 = Vector2(3.0, 18.0)
## Quanto a câmera abre para mostrar o mapa.
@export var fall_view: float = 2.4
## O mesmo quando a fumaça abre: perto, para se ver quem morreu em volta dele.
@export var ruin_view: float = 0.6
## Quadros do impacto até a câmera abrir outra vez: a fumaça já saiu e ele já está de pé.
@export var ruin_hold: int = 135
