class_name Score
extends Node
## A música da missão em camadas que tocam juntas: exploração sempre, a de combate entra com
## inimigo acordado e a da luta final com o chefe. Por baixo, o som de cada andar.

enum Mood { EXPLORE, FIGHT, FINAL }

const LAYERS: Array[String] = [
	"res://audio/music/mission_base.ogg",
	"res://audio/music/mission_fight.ogg",
	"res://audio/music/mission_final.ogg",
]
const AMBIENCE: String = "res://audio/ambience/%s.ogg"
const SILENT: float = -60.0
const RISE_DB: float = 70.0
## A de combate sai devagar, para não ligar e desligar entre um inimigo e outro.
const FALL_DB: float = 14.0
const MUSIC_DB: float = -9.0
const AMBIENCE_DB: float = -12.0

var mood: Mood = Mood.EXPLORE

var _layers: AudioStreamSynchronized = AudioStreamSynchronized.new()
var _music: AudioStreamPlayer = AudioStreamPlayer.new()
var _air: AudioStreamPlayer = AudioStreamPlayer.new()
var _volumes: Array[float] = [0.0, SILENT, SILENT]


static func looping(path: String) -> AudioStreamOggVorbis:
	var stream: AudioStreamOggVorbis = load(path)
	stream.loop = true
	return stream


## Volume que cada camada deve ter neste clima.
static func goal(layer: int, now: Mood) -> float:
	match layer:
		1:
			return 0.0 if now != Mood.EXPLORE else SILENT
		2:
			return 0.0 if now == Mood.FINAL else SILENT
	return 0.0 if now == Mood.EXPLORE else -5.0


func _ready() -> void:
	name = "Score"
	_layers.stream_count = LAYERS.size()
	for i: int in LAYERS.size():
		_layers.set_sync_stream(i, looping(LAYERS[i]))
		_layers.set_sync_stream_volume(i, _volumes[i])
	_music.stream = _layers
	_music.bus = &"Music"
	_music.volume_db = MUSIC_DB
	_air.bus = &"Ambience"
	_air.volume_db = AMBIENCE_DB
	add_child(_music)
	add_child(_air)
	_music.play()


func set_floor(ambience: String) -> void:
	_air.stream = looping(AMBIENCE % ambience)
	_air.play()


func _process(delta: float) -> void:
	for i: int in LAYERS.size():
		var to: float = goal(i, mood)
		var speed: float = RISE_DB if to > _volumes[i] else FALL_DB
		_volumes[i] = move_toward(_volumes[i], to, speed * delta)
		_layers.set_sync_stream_volume(i, _volumes[i])
