class_name GradeTable
extends Resource
## Escada de graus. Valores reais em data/grades.tres.

const PATH: String = "res://data/grades.tres"

@export var grades: Array[GradeData] = []


static func load_table() -> GradeTable:
	return load(PATH) as GradeTable


## Grau de uma placa ("3E" → E). Letra fora da tabela usa o primeiro grau.
func of_tag(tag: String) -> GradeData:
	for grade: GradeData in grades:
		if grade.letter == tag.right(1):
			return grade
	return grades[0]
