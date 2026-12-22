class_name SkillPath
extends Resource
## Um caminho de habilidade de um número. Valores reais em data/paths/.

## Nome interno, usado no código e no arquivo salvo.
@export var id: StringName = &""
## Número que pode aprender; 0 = atributo de base, de todos.
@export var number: int = 1
@export var display_name: String = ""
## O que faz, em uma linha, mostrado no vestiário.
@export var effect: String = ""
## Força em cada nível; o tamanho da lista é o nível máximo.
@export var values: Array[float] = []
