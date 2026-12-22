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
@export var color: Color = Color.WHITE
@export var accent: Color = Color.WHITE
## Só dá para chamar a partir deste grau; vazio = desde o começo.
@export var unlock_letter: String = ""

@export_group("Combate")
@export var strike: AttackData
@export var speed: float = 9.0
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

@export_group("Meteoro")
@export var fall_frames: int = 210
