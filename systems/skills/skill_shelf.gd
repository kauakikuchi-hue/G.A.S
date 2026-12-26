class_name SkillShelf
extends RefCounted
## As melhorias em grade: uma coluna por caminho e uma fileira por nível. Preço e limite são os do
## SkillSet: um ponto por nível, do bolso certo.


static func rows(learned: SkillSet, paths: Array[SkillPath]) -> Array[ShopRow]:
	var found: Array[ShopRow] = []
	for level: int in range(1, _depth(paths) + 1):
		for path: SkillPath in paths:
			found.append(_row(learned, path, level))
	return found


## Aprende o nível deste cartão. Só vale o próximo de cada caminho.
static func learn(learned: SkillSet, paths: Array[SkillPath], index: int) -> bool:
	if index < 0 or index >= paths.size() * _depth(paths):
		return false
	var path: SkillPath = paths[index % paths.size()]
	if learned.level(path.id) != index / paths.size():
		return false
	return learned.learn(path)


## Quanto há para gastar nestes caminhos: "2 pontos", "1 treino".
static func purse(learned: SkillSet, paths: Array[SkillPath]) -> String:
	var basic: bool = paths[0].number == 0
	return amount(learned.training if basic else learned.points, _unit(paths[0]))


static func amount(count: int, unit: String) -> String:
	return "%d %s%s" % [count, unit, "" if count == 1 else "s"]


static func _row(learned: SkillSet, path: SkillPath, level: int) -> ShopRow:
	var known: int = learned.level(path.id)
	var next: bool = level == known + 1
	var price: String = amount(1, _unit(path))
	var row: ShopRow = ShopRow.make(
		path.display_name,
		path.effect,
		"comprado" if level <= known else price,
		next,
		learned.can_learn(path)
	)
	row.is_owned = level <= known
	row.gain = path.gain_text(level)
	row.verb = "APRENDER"
	row.level = level
	row.levels = path.values.size()
	row.image = path.id
	row.prop = path.id
	return row


static func _unit(path: SkillPath) -> String:
	return "treino" if path.number == 0 else "ponto"


static func _depth(paths: Array[SkillPath]) -> int:
	return paths[0].values.size() if paths else 0
