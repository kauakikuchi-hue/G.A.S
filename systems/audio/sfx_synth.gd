class_name SfxSynth
extends RefCounted
## Sons de protótipo gerados em código, até os sons de verdade chegarem.

const RATE: int = 22050

## Cada som é gerado uma vez só e reaproveitado por todos.
static var _cache: Dictionary = {}


## Acerto em duas camadas: estalo seco (ruído curto) e corpo grave (seno caindo).
static func make_hit() -> AudioStreamWAV:
	if _cache.has("hit"):
		return _cache["hit"]
	var length: int = int(RATE * 0.14)
	var data: PackedByteArray = PackedByteArray()
	data.resize(length * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	var phase: float = 0.0
	for i: int in length:
		var t: float = float(i) / RATE
		var crack: float = rng.randf_range(-1.0, 1.0) * exp(-t * 90.0)
		var freq: float = lerpf(140.0, 55.0, minf(t / 0.12, 1.0))
		phase += TAU * freq / RATE
		var body: float = sin(phase) * exp(-t * 28.0)
		var s: float = clampf(crack * 0.55 + body * 0.75, -1.0, 1.0)
		data.encode_s16(i * 2, int(s * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_cache["hit"] = wav
	return wav


## Golpe no ar (sem acerto): sopro curto de ruído filtrado.
static func make_swing() -> AudioStreamWAV:
	if _cache.has("swing"):
		return _cache["swing"]
	var length: int = int(RATE * 0.1)
	var data: PackedByteArray = PackedByteArray()
	data.resize(length * 2)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var last: float = 0.0
	for i: int in length:
		var t: float = float(i) / RATE
		var env: float = sin(PI * t / 0.1)
		last = lerpf(last, rng.randf_range(-1.0, 1.0), 0.25)
		data.encode_s16(i * 2, int(clampf(last * env * 0.5, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_cache["swing"] = wav
	return wav


## Aviso de ataque: dois bipes curtos subindo, sempre iguais.
static func make_warning() -> AudioStreamWAV:
	if _cache.has("warning"):
		return _cache["warning"]
	var length: int = int(RATE * 0.2)
	var data: PackedByteArray = PackedByteArray()
	data.resize(length * 2)
	for i: int in length:
		var t: float = float(i) / RATE
		var second: bool = t >= 0.1
		var local: float = t - 0.1 if second else t
		var freq: float = 660.0 if second else 440.0
		var s: float = sin(TAU * freq * local) * sin(PI * local / 0.1)
		data.encode_s16(i * 2, int(s * 0.7 * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_cache["warning"] = wav
	return wav


## Encaixe do pente ou da bala: estalo metálico muito curto.
static func make_click() -> AudioStreamWAV:
	if _cache.has("click"):
		return _cache["click"]
	var length: int = int(RATE * 0.05)
	var data: PackedByteArray = PackedByteArray()
	data.resize(length * 2)
	for i: int in length:
		var t: float = float(i) / RATE
		var s: float = (sin(TAU * 2100.0 * t) + sin(TAU * 3170.0 * t)) * 0.4 * exp(-t * 110.0)
		data.encode_s16(i * 2, int(s * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_cache["click"] = wav
	return wav


## Inalada do gás: chiado grave que sobe.
static func make_gas() -> AudioStreamWAV:
	if _cache.has("gas"):
		return _cache["gas"]
	var length: int = int(RATE * 0.45)
	var data: PackedByteArray = PackedByteArray()
	data.resize(length * 2)
	var noise: float = 0.0
	var phase: float = 0.0
	for i: int in length:
		var t: float = float(i) / length
		noise = lerpf(noise, randf_range(-1.0, 1.0), 0.1 + 0.4 * t)
		phase += TAU * lerpf(90.0, 320.0, t * t) / RATE
		var s: float = (noise * 0.6 + sin(phase) * 0.35) * sin(PI * t)
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var wav: AudioStreamWAV = AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.stereo = false
	wav.data = data
	_cache["gas"] = wav
	return wav
