class_name RunSave
extends RefCounted
## Guarda a run em disco entre uma missão e outra. Arquivo estragado vale como nenhum.

const VERSION: int = 1
const DATA_DIR: String = "res://data/"

## Os testes trocam o caminho para não mexer na run de verdade.
static var path: String = "user://run.json"


## Tudo o que a run tem, em dados simples.
static func pack(
	tag: String, money: int, old: String, members: Dictionary, extras: Dictionary = {}
) -> Dictionary:
	var saved: Dictionary = {}
	for number: int in members:
		saved[str(number)] = _member_data(members[number])
	# O número do jogador também fica na raiz, como nos arquivos antigos.
	var data: Dictionary = _member_data(members[tag.to_int()])
	(
		data
		. merge(
			{
				"version": VERSION,
				"tag": tag,
				"money": money,
				"promoted_from": old,
				"members": saved,
			}
		)
	)
	data.merge(extras)
	return data


static func write(
	tag: String, money: int, old: String, members: Dictionary, extras: Dictionary = {}
) -> void:
	var data: Dictionary = pack(tag, money, old, members, extras)
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data, "\t"))


## Apaga a run guardada.
static func erase() -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)


static func _member_data(member: Dictionary) -> Dictionary:
	var gas: GasState = member["gas"]
	return {
		"reload_time": member["reload_time"],
		"body": gas.body.resource_path,
		"power": gas.power.resource_path,
		"disease": gas.disease.resource_path if gas.disease else "",
		"max_fraction": gas.max_fraction,
		"revealed": gas.revealed,
		"reactions": gas.reactions.map(func(r: GasReaction) -> String: return String(r.id)),
		"skills": (member["skills"] as SkillSet).to_data(),
	}


## A equipe guardada, por número. Vazio se nem o número do jogador se aproveita.
static func members_from(data: Dictionary, settings: GasSettings) -> Dictionary:
	if data.is_empty():
		return {}
	var own: Dictionary = _member_from(data, settings, str(data["tag"]).to_int())
	if own.is_empty():
		return {}
	var members: Dictionary = {}
	var saved: Dictionary = data["members"] if data.get("members") is Dictionary else {}
	for number: int in range(1, 6):
		if not saved.get(str(number)) is Dictionary:
			continue
		var member: Dictionary = _member_from(saved[str(number)], settings, number)
		if not member.is_empty():
			members[number] = member
	members[str(data["tag"]).to_int()] = own
	return members


static func _member_from(data: Dictionary, settings: GasSettings, number: int) -> Dictionary:
	var gas: GasState = gas_from(data, settings)
	if gas == null:
		return {}
	var reload: float = clampf(float(data.get("reload_time", 1.0)), 0.1, 1.0)
	return {
		"gas": gas, "reload_time": reload, "skills": SkillSet.from_data(data.get("skills"), number)
	}


## Vazio se não há run guardada ou se o arquivo não serve.
static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser: JSON = JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	return checked(parser.data if parser.data is Dictionary else {})


## Os dados, ou vazio se não são de uma run desta versão.
static func checked(data: Dictionary) -> Dictionary:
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
	_read_reactions(state, data.get("reactions"))
	return state


## Run antiga não tem o campo: fica sem reação.
static func _read_reactions(state: GasState, saved: Variant) -> void:
	for id: Variant in saved if saved is Array else []:
		state.add_reaction(GasReaction.by_id(StringName(str(id))))


static func _is_tag(tag: String) -> bool:
	return tag.length() == 2 and tag[0] in "12345" and tag[1] in "ABCDEF"


## Só carrega dados do próprio jogo.
static func _resource(data: Dictionary, key: String) -> Resource:
	var file: String = str(data.get(key, ""))
	if not file.begins_with(DATA_DIR) or ".." in file or not ResourceLoader.exists(file):
		return null
	return load(file)
