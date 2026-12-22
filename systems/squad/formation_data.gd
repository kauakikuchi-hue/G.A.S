class_name FormationData
extends Resource
## Uma formação do líder: onde cada aliado fica e o bônus de quem está na posição.

@export var display_name: String = ""
## Lugares em relação ao agente que o grupo acompanha, com a frente em -Z.
@export var slots: Array[Vector3] = []
## Distância do lugar até onde o aliado se afasta para lutar.
@export var leash: float = 3.0
## Velocidade de andar de quem está na posição.
@export var speed: float = 1.0
## Quanto a espera entre curas do 5 passa mais rápido.
@export var medic_rate: float = 1.0
## Quanto a câmera abre.
@export var vision: float = 1.0
