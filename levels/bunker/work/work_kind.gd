class_name WorkKind
extends Resource
## Um trabalho da missão: quem sabe, quanto demora e em que objeto. Os valores ficam em data/work/.

## O que aparece no botão, ex.: "LIGAR O GERADOR".
@export var title: String = ""
## Agente que sabe fazer; 0 = qualquer pessoa.
@export_range(0, 5) var number: int = 0
## Quadros de trabalho; 0 = nunca acaba, vale enquanto alguém está nele.
@export var frames: float = 90.0
## Com uma pessoa a esta distância, a IA do número certo vai trabalhar.
@export var call_distance: float = 8.0
@export_group("Objeto")
## Comprimento em x e frente em z, com a origem no meio dele, no chão.
@export var model: PackedScene
@export var parts: Array[WorkPart] = []
## Comprimento e fundo, em quadrados do mapa.
@export var size: Vector2i = Vector2i.ONE
## Falso = dá para passar por cima, como o ferido no chão.
@export var solid: bool = true
## Mesa comprida, com um lugar para cada coisa: quantos lugares e de quanto em quanto. Cada lugar
## tem a régua dele e a parte de mesmo número.
@export_range(1, 5) var sections: int = 1
@export var section_gap: float = 1.2
@export_subgroup("Régua de luzes")
## Meio da régua, o comprimento dela (0 = sem régua) e quanto ela se deita para a câmera, em graus.
@export var lamps_at: Vector3 = Vector3(0.0, 0.9, 0.5)
@export var lamps_wide: float = 0.6
@export var lamps_tilt: float = 30.0


## Onde fica este lugar da mesa, ao longo dela.
func section_at(index: int) -> float:
	return (index - (sections - 1) * 0.5) * section_gap
