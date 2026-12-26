class_name AntennaGame
extends RadioGame
## Antena: o sinal anda, e a mira tem de ficar em cima dele até a barra encher.

const SPEED: float = 0.019
const WIDTH: float = 0.12
const NEED: int = 140
const DRAIN: int = 1
const BARS: int = 24

var mark: float = 0.5
var signal_at: float = 0.5
var caught: int = 0

var _turn: float = 0.0
var _pace: float = 1.0


func _init() -> void:
	title = "ANTENA"
	hint = "fique no sinal"
	keys = [[LEFT, RIGHT]]
	limit = 360


func _deal(rng: RandomNumberGenerator) -> void:
	caught = 0
	_turn = rng.randf_range(0.0, TAU)
	_pace = rng.randf_range(0.8, 1.15) * (1.0 if rng.randf() < 0.5 else -1.0)
	mark = 0.5
	_drift()


func _play(pilot: Pilot) -> int:
	_drift()
	mark = clampf(mark + side(pilot) * SPEED, 0.0, 1.0)
	caught = maxi(caught + (2 if _is_near() else 0) - DRAIN, 0)
	return HIT if caught >= NEED else RUNNING


func _drift() -> void:
	var t: float = _turn + age / 60.0 * _pace
	signal_at = 0.5 + 0.27 * sin(t * 1.3) + 0.15 * sin(t * 2.9 + 1.0)


func _is_near() -> bool:
	return absf(mark - signal_at) <= WIDTH


func paint(on: CanvasItem) -> void:
	for i: int in BARS:
		var place: float = i / (BARS - 1.0)
		var off: float = (place - signal_at) / WIDTH
		var noise: float = 14.0 + 7.0 * sin(i * 2.4 + age * 0.21) + 4.0 * sin(i * 5.1 - age * 0.33)
		var high: float = noise + 100.0 * exp(-off * off * 0.8)
		var color: Color = ICE if absf(place - mark) <= WIDTH * 0.8 else GREY
		on.draw_rect(Rect2(20.0 + i * 17.6, 216.0 - high, 12.0, high), color)
	var x: float = 26.0 + mark * 404.8
	var tip: PackedVector2Array = [
		Vector2(x - 14.0, 66.0), Vector2(x + 14.0, 66.0), Vector2(x, 84.0)
	]
	on.draw_colored_polygon(tip, MenuStyle.INK)
	on.draw_rect(Rect2(20.0, 236.0, 420.0, 12.0), DARK)
	on.draw_rect(Rect2(20.0, 236.0, 420.0 * caught / NEED, 12.0), ICE)
