class_name RunSave
extends RefCounted
## Guarda a run em disco entre uma missão e outra. Arquivo estragado vale como nenhum.

const VERSION: int = 1
const DATA_DIR: String = "res://data/"

## Os testes trocam o caminho para não mexer na run de verdade.
static var path: String = "user://run.json"


static func write(tag: String, money: int, reload_time: float, old: String, gas: GasState) -> void:
	var data: Dictionary = {
		"version": VERSION,
		"tag": tag,
		"money": money,
		"reload_time": reload_time,
		"promoted_from": old,
		"body": gas.body.resource_path,
		"power": gas.power.resource_path,
		"disease": gas.disease.resource_path if gas.disease else "",
		"max_fraction": gas.max_fraction,
		"revealed": gas.revealed,
	}
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


## Vazio se não há run guardada ou se o arquivo não serve.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Dictionary = parser.data if parser.data is Dictionary else {}
	if int(data.get("version", 0)) != VERSION or not _is_tag(str(data.get("tag", ""))):
		return {}
	return data


## Estado do gás guardado, ou null se o corpo ou o poder não existem mais.
static func gas_from(data: Dictionary, settings: GasSettings) -> GasState:
	var state: GasState = GasState.new(settings)
	state.body = _resource(data, "body") as BodyType
	state.power = _resource(data, "power") as GasPower
	if state.body == null or state.power == null:
		return null
	state.disease = _resource(data, "disease") as Disease
	state.max_fraction = clampf(float(data.get("max_fraction", 1.0)), settings.health_cost, 1.0)
	state.revealed = bool(data.get("revealed", false))
	return state


static func _is_tag(tag: String) -> bool:
	return tag.length() == 2 and tag[0] in "12345" and tag[1] in "ABCDEF"


## Só carrega dados do próprio jogo.
static func _resource(data: Dictionary, key: String) -> Resource:
	var file: String = str(data.get(key, ""))
	if not file.begins_with(DATA_DIR) or ".." in file or not ResourceLoader.exists(file):
		return null
	return load(file)
