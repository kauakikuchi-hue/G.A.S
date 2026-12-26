class_name Sfx
extends RefCounted
## Os sons do jogo, por nome. Som com variações sorteia uma a cada vez, sem repetir a última.
## Avisos de ataque ficam no canal de avisos, que abaixa a música; menus e ordens, no canal da
## interface, com volume próprio nas opções.

const FOLDER: String = "res://audio/sfx/"
const EFFECTS: StringName = &"Effects"
const ALERTS: StringName = &"Alerts"
const INTERFACE: StringName = &"Interface"
const WOBBLE: float = 1.05

static var _streams: Dictionary[StringName, AudioStream] = {}


## Prepara um tocador (2D ou 3D) com este som.
static func dress(player: Node, sound: StringName, volume_db: float = 0.0) -> void:
	player.set(&"stream", stream(sound))
	player.set(&"volume_db", volume_db)
	player.set(&"bus", bus_of(sound))


## Toca uma vez e some.
static func once(on: Node, sound: StringName, volume_db: float = 0.0) -> void:
	var player: AudioStreamPlayer = AudioStreamPlayer.new()
	dress(player, sound, volume_db)
	player.finished.connect(player.queue_free)
	on.add_child(player)
	player.play()


static func bus_of(sound: StringName) -> StringName:
	if is_alert(sound):
		return ALERTS
	return INTERFACE if is_interface(sound) else EFFECTS


static func is_interface(sound: StringName) -> bool:
	return (
		sound.begins_with("ui_") or sound in [&"buy", &"order", &"click", &"code_ok", &"code_bad"]
	)


static func is_alert(sound: StringName) -> bool:
	return sound.begins_with("warn_") or sound in [&"roar", &"alarm", &"hurt"]


static func stream(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		_streams[sound] = _load(sound)
	return _streams[sound]


static func _load(sound: StringName) -> AudioStream:
	var single: String = FOLDER + sound + ".ogg"
	if ResourceLoader.exists(single):
		return load(single)
	var mixed: AudioStreamRandomizer = AudioStreamRandomizer.new()
	mixed.random_pitch = WOBBLE
	while true:
		var file: String = "%s%s_%d.ogg" % [FOLDER, sound, mixed.streams_count]
		if not ResourceLoader.exists(file):
			break
		mixed.add_stream(-1, load(file))
	if mixed.streams_count == 0:
		push_error("Som que não existe: " + sound)
	return mixed
