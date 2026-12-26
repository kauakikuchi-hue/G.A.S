class_name WorkPart
extends Resource
## Uma parte que se mexe num objeto de trabalho: manivela, volante, alavanca, porta.

@export var model: PackedScene
## Onde fica o eixo dela, medido do meio do objeto no chão ou do eixo da parte que a carrega.
@export var at: Vector3 = Vector3.ZERO
## Como ela está antes do trabalho, em graus.
@export var rest: Vector3 = Vector3.ZERO
## Quanto gira, em graus, e quanto anda, em metros, do começo ao fim do trabalho.
@export var turn: Vector3 = Vector3.ZERO
@export var slide: Vector3 = Vector3.ZERO
## Fica parada durante o trabalho e só se mexe quando ele termina.
@export var at_end: bool = false
## Depois de pronto, segue girando sozinha: motor, ventilador.
@export var runs_on: bool = false
## Número da parte que carrega esta; -1 = o próprio objeto.
@export var carried_by: int = -1


## Onde e como a parte está com o trabalho neste ponto, de 0 a 1.
func pose(done: float) -> Transform3D:
	var first: Basis = Basis.from_euler(rest * (PI / 180.0))
	var spin: Basis = Basis.from_euler(turn * done * (PI / 180.0))
	return Transform3D(first * spin, at + slide * done)
