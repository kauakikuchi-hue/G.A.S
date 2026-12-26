class_name SkillPath
extends Resource
## Um caminho de habilidade de um número. Valores reais em data/paths/.

## Nome interno, usado no código e no arquivo salvo.
@export var id: StringName = &""
## Número que pode aprender; 0 = atributo de base, de todos.
@export var number: int = 1
@export var display_name: String = ""
## O que faz, em uma linha, mostrado na tela de compras.
@export var effect: String = ""
## Quanto cada nível dá: {n} vira o valor; {pct}, ele em porcentagem; {s}, os quadros em segundos.
@export var gain: String = ""
## Força em cada nível; o tamanho da lista é o nível máximo.
@export var values: Array[float] = []


func gain_text(level: int) -> String:
	var value: float = values[level - 1]
	var seconds: String = String.num(value / 60.0, 1).replace(".", ",")
	return gain.format({"n": roundi(value), "pct": "%d%%" % roundi(value * 100.0), "s": seconds})
