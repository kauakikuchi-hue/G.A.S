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


## Põe os volumes e a tela como o jogador deixou.
static func apply() -> void:
	_set_volume(&"Music", value("music"))
	_set_volume(&"Ambience", value("effects"))
	_set_volume(&"Effects", value("effects"))
	if DisplayServer.get_name() == "headless" or OS.has_feature("mobile"):
		return
	var now: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	var full: bool = now == DisplayServer.WINDOW_MODE_FULLSCREEN
	if full != value("fullscreen"):
		DisplayServer.window_set_mode(
			(
				DisplayServer.WINDOW_MODE_FULLSCREEN
				if value("fullscreen")
				else DisplayServer.WINDOW_MODE_WINDOWED
			)
		)


static func _set_volume(bus: StringName, level: float) -> void:
	var index: int = AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(index, level < 0.05)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(level, 0.05)))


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
