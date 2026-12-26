class_name TrophyBook
extends RefCounted
## As contas do jogador e os troféus que elas renderam. Valem para todas as carreiras: ficam num
## arquivo só delas, e começar de novo não apaga. Arquivo estragado vale como nenhum.

const VERSION: int = 1
const FOLDER: String = "res://data/trophies/"
const FINISHED: StringName = &"finished"
const FLOORS: StringName = &"floors"
const MISSIONS: StringName = &"missions"
## Missões vencidas sem ninguém cair.
const CLEAN: StringName = &"clean"
## Vezes em que o herói ficou com a glória.
const SHADOW: StringName = &"shadow"
## O maior grau da equipe, de 1 (F) a 6 (A).
const GRADE: StringName = &"grade"
## Por tipo de mutante e por vilão; o fim do nome vem da cena dele.
const FINISHED_KIND: String = "finished_"
const BEAT_KIND: String = "beat_"
const ENEMY: String = "res://enemies/enemy_%s.tscn"
const MOST: int = 999999

## Os testes trocam o caminho para não mexer nos troféus de verdade.
static var path: String = "user://trophies.json"

static var _all: Array[TrophyData] = []
static var _counts: Dictionary[StringName, int] = {}
static var _won: Array[StringName] = []
static var _loaded: bool = false


## Todos os troféus, na ordem do salão.
static func all() -> Array[TrophyData]:
	if _all.is_empty():
		for file: String in ResourceLoader.list_directory(FOLDER):
			if file.ends_with(".tres"):
				_all.append(load(FOLDER + file) as TrophyData)
		_all.sort_custom(func(a: TrophyData, b: TrophyData) -> bool: return a.place < b.place)
	return _all


static func find(id: StringName) -> TrophyData:
	for trophy: TrophyData in all():
		if trophy.id == id:
			return trophy
	return null


## Se alguma parte do jogo alimenta esta conta.
static func knows(fact: StringName) -> bool:
	if fact in [FINISHED, FLOORS, MISSIONS, CLEAN, SHADOW, GRADE]:
		return true
	for start: String in [FINISHED_KIND, BEAT_KIND]:
		if fact.begins_with(start) and ResourceLoader.exists(ENEMY % fact.trim_prefix(start)):
			return true
	return false


static func count(fact: StringName) -> int:
	_open()
	return _counts.get(fact, 0)


static func progress(trophy: TrophyData) -> int:
	return trophy.goal if is_won(trophy) else mini(count(trophy.fact), trophy.goal)


static func progress_text(trophy: TrophyData) -> String:
	return "%d/%d" % [progress(trophy), trophy.goal]


## Ganho uma vez, ganho para sempre, mesmo que a meta mude depois.
static func is_won(trophy: TrophyData) -> bool:
	_open()
	return trophy.id in _won


## Soma na conta. Devolve os troféus que saíram agora.
static func add(fact: StringName, amount: int = 1) -> Array[TrophyData]:
	return _set_count(fact, count(fact) + amount)


## Conta que só guarda o melhor resultado.
static func reach(fact: StringName, value: int) -> Array[TrophyData]:
	return _set_count(fact, maxi(count(fact), value))


static func save() -> void:
	_open()
	var counts: Dictionary = {}
	for fact: StringName in _counts:
		counts[String(fact)] = _counts[fact]
	var won: Array = _won.map(func(id: StringName) -> String: return String(id))
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file:
		var data: Dictionary = {"version": VERSION, "counts": counts, "won": won}
		file.store_string(JSON.stringify(data, "\t"))


## Esquece o que está na memória; a próxima consulta relê o arquivo.
static func clear() -> void:
	_counts = {}
	_won = []
	_loaded = false


static func _set_count(fact: StringName, value: int) -> Array[TrophyData]:
	_counts[fact] = clampi(value, 0, MOST)
	var fresh: Array[TrophyData] = []
	for trophy: TrophyData in all():
		if trophy.fact == fact and _counts[fact] >= trophy.goal and trophy.id not in _won:
			_won.append(trophy.id)
			fresh.append(trophy)
	return fresh


static func _open() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(path):
		return
	var parser: JSON = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary:
		return
	var data: Dictionary = parser.data
	if int(data.get("version", 0)) != VERSION:
		return
	var counts: Dictionary = data["counts"] if data.get("counts") is Dictionary else {}
	for key: Variant in counts:
		if counts[key] is float or counts[key] is int:
			_counts[StringName(str(key))] = int(clampf(float(counts[key]), 0.0, MOST))
	for id: Variant in data["won"] if data.get("won") is Array else []:
		var trophy: TrophyData = find(StringName(str(id)))
		if trophy and trophy.id not in _won:
			_won.append(trophy.id)
