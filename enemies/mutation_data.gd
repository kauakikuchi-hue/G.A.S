class_name MutationData
extends Resource
## Números da mutação pelo gás. Valores reais em data/mutation.tres.

@export_group("Nuvem")
@export var cloud_radius: float = 2.0
@export var cloud_frames: int = 480
## Chance de cada mutante mudar, uma vez por nuvem.
@export var chance: float = 0.5
## Mutados vivos ao mesmo tempo.
@export var max_alive: int = 2

@export_group("Rugido")
@export var roar_frames: int = 72
## Dano a mais que ele sofre enquanto ruge.
@export var roar_weakness: float = 1.5
## Quadros com o jogo parado e a câmera nele, só na primeira da sala.
@export var focus_frames: int = 48

@export_group("Papéis")
@export var frenzy_speed: float = 1.35
@export var ricochets: int = 2
@export var ricochet_startup: int = 26
@export var shell_deg: float = 270.0
## Quadros entre o primeiro e o segundo tiro do atirador.
@export var second_shot_frames: int = 50
@export var prisoners: int = 2
