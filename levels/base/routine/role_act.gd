class_name RoleAct
extends RefCounted
## Um pedaço do que alguém faz num acontecimento: um clipe, onde o corpo está e por quantos quadros.

const TICKS: float = 60.0
## Tempo, em segundos, para pegar o passo e para parar.
const RAMP: float = 0.35

var from: int = 0
var ticks: int = 1
var clip: String = "stand"
## Dá para parar aqui no meio, se a casa inteira for brindar.
var can_pause: bool = true
## Quem anda abre as portas; quem já entrou no elevador, não.
var opens_doors: bool = true

var start: Vector3 = Vector3.ZERO
var stop: Vector3 = Vector3.ZERO
## Entre quais quadros o corpo vai de `start` a `stop`, e entre quais vira.
var move: Vector2 = Vector2.ZERO
var turn: Vector2 = Vector2.ZERO
var yaw_start: float = 0.0
var yaw_stop: float = 0.0
## Passo à frente de um golpe, em metros, e os quadros: sai, chegou, começa a voltar, voltou.
var lunge: Vector3 = Vector3.ZERO
var lunge_ticks: Vector4 = Vector4.ZERO

var path: WalkPath
## Metros por segundo de clipe: é a distância que dá o passo, então o pé nunca escorrega.
var stride: float = 1.0
## Anda aos trancos: corre um pouco, quase para, corre de novo.
var is_drunk: bool = false

## A última distância calculada: lugar, giro e clipe pedem a mesma no mesmo quadro.
var _far: float = 0.0
var _far_tick: float = -1.0


static func ticks_to_walk(length: float, pace: float) -> int:
	return maxi(ceili((length / pace + RAMP) * TICKS), 1)


## Quantos metros do caminho já foram neste quadro.
func gone(tick: float) -> float:
	if tick != _far_tick:
		_far_tick = tick
		_far = _measure(tick)
	return _far


func place(tick: float) -> Vector3:
	if path:
		return path.at(gone(tick))
	var spot: Vector3 = start.lerp(stop, _part(tick, move))
	if lunge:
		var there: float = _part(tick, Vector2(lunge_ticks.x, lunge_ticks.y))
		spot += lunge * (there - _part(tick, Vector2(lunge_ticks.z, lunge_ticks.w)))
	return spot


func yaw(tick: float) -> float:
	if path:
		return path.yaw_at(gone(tick))
	return lerp_angle(yaw_start, yaw_stop, _part(tick, turn))


## Em que segundo do clipe ele está, contando as voltas.
func clip_time(tick: float) -> float:
	return gone(tick) / stride if path else tick / TICKS


func _measure(tick: float) -> float:
	var whole: float = ticks / TICKS
	var now: float = clampf(tick / TICKS, 0.0, whole)
	if is_drunk:
		now += 0.2 * sin(now * TAU / 1.7) * minf(minf(now, whole - now), 1.0)
	var top: float = path.length / (whole - RAMP)
	if whole <= RAMP * 2.0:
		return path.length * smoothstep(0.0, 1.0, now / whole)
	if now < RAMP:
		return top * now * now / (2.0 * RAMP)
	if now > whole - RAMP:
		var left: float = whole - now
		return path.length - top * left * left / (2.0 * RAMP)
	return top * (now - RAMP * 0.5)


func _part(tick: float, window: Vector2) -> float:
	if window.y <= window.x:
		return 1.0
	return smoothstep(window.x, window.y, tick)
