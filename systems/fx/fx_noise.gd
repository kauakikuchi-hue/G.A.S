class_name FxNoise
extends RefCounted
## As duas texturas de ruído do jogo, feitas uma vez só e sem emenda.

static var _cloud: ImageTexture
static var _swell: ImageTexture


## Manchas com detalhe fino: fumaça, sujeira, gás.
static func cloud() -> ImageTexture:
	if _cloud == null:
		var source: FastNoiseLite = FastNoiseLite.new()
		source.seed = 5
		source.frequency = 0.02
		source.fractal_octaves = 4
		_cloud = ImageTexture.create_from_image(source.get_seamless_image(256, 256))
	return _cloud


## Ondas largas e lisas, para poça e marola.
static func swell() -> ImageTexture:
	if _swell == null:
		var source: FastNoiseLite = FastNoiseLite.new()
		source.seed = 11
		source.frequency = 0.035
		source.fractal_type = FastNoiseLite.FRACTAL_NONE
		_swell = ImageTexture.create_from_image(source.get_seamless_image(128, 128))
	return _swell
