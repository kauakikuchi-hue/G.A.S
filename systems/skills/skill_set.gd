class_name SkillSet
extends RefCounted
## O que um agente aprendeu: pontos guardados e o nível em cada caminho. Sem nada visual.

var points: int = 0
## Pontos dos atributos de base, à parte dos caminhos.
var training: int = 0

var _tree: SkillTree
var _levels: Dictionary = {}


func _init() -> void:
	_tree = SkillTree.load_tree()
	points = _tree.start_points


func level(id: StringName) -> int:
	return _levels.get(id, 0)


## Força do caminho no nível atual; 0 se não aprendeu.
func value(id: StringName) -> float:
	var at: int = level(id)
	return _tree.find(id).values[at - 1] if at > 0 else 0.0


func can_learn(path: SkillPath) -> bool:
	var budget: int = training if path.number == 0 else points
	return budget > 0 and level(path.id) < path.values.size()


func learn(path: SkillPath) -> bool:
	if not can_learn(path):
		return false
	if path.number == 0:
		training -= 1
	else:
		points -= 1
	_levels[path.id] = level(path.id) + 1
	return true


## Ganha um nível sem pagar. Sem caminho, ou com ele cheio, vira um ponto.
func receive(path: SkillPath) -> void:
	if path == null or level(path.id) >= path.values.size():
		points += 1
	else:
		_levels[path.id] = level(path.id) + 1


func to_data() -> Dictionary:
	var levels: Dictionary = {}
	for id: StringName in _levels:
		levels[String(id)] = _levels[id]
	return {"points": points, "training": training, "levels": levels}


## Aproveita só o que existe no jogo e serve a este número.
static func from_data(data: Variant, number: int) -> SkillSet:
	var found: SkillSet = SkillSet.new()
	if not data is Dictionary:
		return found
	var saved: Dictionary = data
	found.points = clampi(int(saved.get("points", 0)), 0, 99)
	found.training = clampi(int(saved.get("training", 0)), 0, 99)
	var levels: Dictionary = saved["levels"] if saved.get("levels") is Dictionary else {}
	for path: SkillPath in found._tree.of_number(number) + found._tree.basics():
		var at: int = clampi(int(levels.get(String(path.id), 0)), 0, path.values.size())
		if at > 0:
			found._levels[path.id] = at
	return found
