class_name SkillTree
extends Resource
## Todos os caminhos. A lista de verdade está em data/skills.tres.

const FILE: String = "res://data/skills.tres"

## Pontos com que um recruta chega.
@export var start_points: int = 1
@export var paths: Array[SkillPath] = []


static func load_tree() -> SkillTree:
	return load(FILE) as SkillTree


func of_number(number: int) -> Array[SkillPath]:
	return paths.filter(func(p: SkillPath) -> bool: return p.number == number)


func basics() -> Array[SkillPath]:
	return of_number(0)


func find(id: StringName) -> SkillPath:
	for path: SkillPath in paths:
		if path.id == id:
			return path
	return null
