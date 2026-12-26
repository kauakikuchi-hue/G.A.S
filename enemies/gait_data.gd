class_name GaitData
extends Resource
## Um jeito de andar de um corpo. A velocidade vem do gerador (art_source/monstros/andar.py).

@export var clip: StringName = &"walk"
## Metros por segundo que o passo cobre com o corpo na escala 1.
@export var speed: float = 1.0
## Anda de lado, para a direita; para a esquerda, o mesmo passo ao contrário.
@export var sideways: bool = false
## O corpo inteiro aponta para onde vai, como quem corre de quatro.
@export var whole: bool = false
