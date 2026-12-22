class_name GameSettings
extends RefCounted
## Escolhas do jogador, guardadas em disco: gore, volumes e tela cheia.

const PATH: String = "user://settings.cfg"
const SECTION: String = "jogo"
const DEFAULTS: Dictionary[String, Variant] = {
	"less_gore": false,
	"kill_cam": true,
	"music": 0.8,
	"effects": 1.0,
	"fullscreen": false,
}

static var _values: Dictionary[String, Variant] = {}


static func value(key: String) -> Variant:
	if _values.is_empty():
		_load()
	return _values[key]


static func change(key: String, new_value: Variant) -> void:
	if _values.is_empty():
		_load()
	_values[key] = new_value
	var file: ConfigFile = ConfigFile.new()
	for each: String in _values:
		file.set_value(SECTION, each, _values[each])
	file.save(PATH)


static func _load() -> void:
	_values = DEFAULTS.duplicate()
	var file: ConfigFile = ConfigFile.new()
	if file.load(PATH) != OK:
		return
	for key: String in DEFAULTS:
		var saved: Variant = file.get_value(SECTION, key, DEFAULTS[key])
		# Arquivo mexido à mão com outro tipo não derruba o jogo.
		if typeof(saved) == typeof(DEFAULTS[key]):
			_values[key] = saved
