class_name TacticsData
extends Resource
## Números do jeito de agir das ameaças. Valores reais em data/tactics.tres.

@export_group("Antes de ver alguém")
## Até onde se afasta do lugar em que nasceu, em metros.
@export var wander_radius: float = 1.6
## Quadros entre um passeio e outro.
@export var wander_every: int = 260
## Metros por segundo do passeio.
@export var wander_speed: float = 1.0
## Um a cada tantos fica parado, dormindo.
@export var doze_every: int = 3
@export_group("Ao perceber")
## Quadros parado de susto: do mais rápido ao mais lento do bando.
@export var react_min: int = 6
@export var react_max: int = 24
## Quanto a velocidade varia de um para outro, para mais e para menos.
@export var pace_spread: float = 0.06
@export_group("Chegando")
## Longe assim do alvo, em metros, ainda dá para escolher por onde chegar.
@export var open_from: float = 4.0
## Quanto cada um do bando abre para o lado, em graus.
@export var fan_deg: float = 50.0
## Quadros que insiste em chegar pelas costas antes de ir reto.
@export var sneak_frames: int = 150
@export_group("Esperando a vez")
## Quadros até tentar de novo; antes disso, só se abrir vaga.
@export var wait_frames: int = 50
@export var circle_distance: float = 4.5
## Fração da velocidade enquanto ronda.
@export var circle_speed: float = 0.6
## Ângulo de sobra entre dois que cercam o mesmo alvo, em graus.
@export var gap_deg: float = 55.0
## O bote falso: de quanto em quanto, por quantos quadros e até que distância.
@export var feint_every: int = 170
@export var feint_frames: int = 26
@export var feint_distance: float = 2.8
## Distância que a investida toma, em fração do alcance de início do golpe.
@export var run_up: float = 0.9
## A quantos metros do alvo o escudo para, na frente dos frágeis.
@export var screen_distance: float = 3.0
@export var screen_speed: float = 0.5
## Quão atrás do alvo quem dá a volta quer chegar.
@export var flank_distance: float = 3.2
@export var flank_speed: float = 0.85
