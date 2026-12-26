class_name RoomTheme
extends Resource
## A cara de um tipo de sala: nome pintado no chão, cor da luz, piso e a peça de cada objeto.
## Valores reais em data/rooms/.

@export var title: String = ""
## Cor das lâmpadas. Vermelho, roxo, azul de cura e amarelo de dano são da luta e não entram aqui.
@export var tone: Color = Color(0.93, 0.95, 1.0)
@export var ground: ShaderMaterial
## Passarela de chapa das portas até o meio.
@export var walkway: bool = true
## Peças por tipo de objeto: "c1" a "c3" (fila de caixas), "k", "m", "b" e, para parede no meio
## da sala, "#" mais o tamanho dela ("#3x1", "#2x2"). Com "+" no lugar de "#", a peça vai em cima do
## bloco de concreto em vez de no lugar dele. Cada peça tem o comprimento em x e a frente em z.
## Havendo mais de uma, elas se alternam.
@export var pieces: Dictionary[String, Array] = {}
@export var walls: WallRun.Kind = WallRun.Kind.PIPES
## Equipamento preso na parede do fundo, um por vão sem lâmpada.
@export var gear: Array[PackedScene] = []
## Peça rente ao chão no meio da sala.
@export var middle: PackedScene
## O meio é um poço: sem piso em cima e com luz lá embaixo.
@export var pit: bool = false
## Faixa listrada em volta das máquinas e contorno em volta das filas de caixas.
@export var hatch: bool = true
@export var bays: bool = false
