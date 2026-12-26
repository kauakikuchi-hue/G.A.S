class_name TuneGame
extends RadioGame
## Sintonia: o botão estica e encolhe a onda; parou igual à de trás, pegou.

const SPEED: float = 0.011
const CLOSE: float = 0.035
const KEEP: int = 22
const FAR: float = 0.28

var knob: float = 0.0
var goal: float = 0.5

var _kept: int = 0


func _init() -> void:
	title = "SINTONIA"
	hint = "iguale a onda"
	keys = [[LEFT, RIGHT]]


func _deal(rng: RandomNumberGenerator) -> void:
	_kept = 0
	goal = rng.randf_range(0.08, 0.92)
	knob = rng.randf()
	if absf(knob - goal) < FAR:
		knob = goal + FAR if goal < 0.5 else goal - FAR


func _play(pilot: Pilot) -> int:
	knob = clampf(knob + side(pilot) * SPEED, 0.0, 1.0)
	_kept = _kept + 1 if absf(knob - goal) <= CLOSE else 0
	return HIT if _kept >= KEEP else RUNNING


func paint(on: CanvasItem) -> void:
	on.draw_polyline(_wave(goal), SOFT, 12.0, true)
	var good: bool = absf(knob - goal) <= CLOSE
	on.draw_polyline(_wave(knob), Color.WHITE if good else ICE, 5.0, true)
	on.draw_rect(Rect2(96.0, 238.0, 260.0, 8.0), DARK)
	on.draw_rect(Rect2(90.0 + 260.0 * knob, 228.0, 12.0, 28.0), MenuStyle.INK)


func _wave(value: float) -> PackedVector2Array:
	var line: PackedVector2Array = PackedVector2Array()
	var pace: float = lerpf(0.026, 0.066, value)
	var high: float = lerpf(38.0, 58.0, value)
	for x: int in range(16, 446, 4):
		line.append(Vector2(x, 146.0 + high * sin((x - 16.0) * pace + age * 0.05)))
	return line
