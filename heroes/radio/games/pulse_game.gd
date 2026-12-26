class_name PulseGame
extends RadioGame
## No pulso: apertar quando o ponteiro passa na faixa, três vezes, cada vez mais rápido.

const ROUNDS: int = 3
const BAND: float = 26.0
const PACES: Array[float] = [2.1, 2.7, 3.3]
const CENTER: Vector2 = Vector2(230.0, 238.0)
const FAR: float = 40.0

## Graus, da direita para a esquerda, como num relógio de pressão.
var needle: float = 0.0
var band: float = 90.0
var hits: int = 0

var _way: float = 1.0
var _bands: Array[float] = []


func _init() -> void:
	title = "NO PULSO"
	hint = "aperte na faixa"
	keys = [[PRESS]]
	limit = 360


func _deal(rng: RandomNumberGenerator) -> void:
	hits = 0
	needle = 8.0
	_way = 1.0
	_bands.clear()
	var last: float = needle
	for i: int in ROUNDS:
		var next: float = rng.randf_range(24.0, 156.0)
		if absf(next - last) < FAR:
			next = last + FAR if last < 90.0 else last - FAR
		_bands.append(next)
		last = next
	band = _bands[0]


func _play(pilot: Pilot) -> int:
	needle += PACES[hits] * _way
	if needle >= 172.0 or needle <= 8.0:
		needle = clampf(needle, 8.0, 172.0)
		_way = -_way
	if not pilot.just_pressed(PRESS):
		return RUNNING
	if absf(needle - band) > BAND * 0.5:
		return MISS
	hits += 1
	if hits >= ROUNDS:
		return HIT
	band = _bands[hits]
	return RUNNING


func paint(on: CanvasItem) -> void:
	on.draw_arc(CENTER, 150.0, deg_to_rad(-172.0), deg_to_rad(-8.0), 48, DARK, 34.0, true)
	var from: float = deg_to_rad(-band - BAND * 0.5)
	var to: float = deg_to_rad(-band + BAND * 0.5)
	on.draw_arc(CENTER, 150.0, from, to, 16, ICE, 34.0, true)
	for angle: int in range(10, 175, 16):
		on.draw_line(_spot(110.0, angle), _spot(120.0, angle), SOFT, 4.0, true)
	on.draw_line(CENTER, _spot(166.0, needle), MenuStyle.INK, 8.0, true)
	on.draw_circle(CENTER, 17.0, MenuStyle.INK, true, -1.0, true)
	write(on, Vector2(16.0, 250.0), "%d/%d" % [hits, ROUNDS], 30, ICE)


static func _spot(reach: float, angle: float) -> Vector2:
	return CENTER + Vector2(cos(deg_to_rad(angle)), -sin(deg_to_rad(angle))) * reach
