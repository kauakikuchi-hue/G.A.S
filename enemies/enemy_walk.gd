class_name EnemyWalk
extends RefCounted
## Escolhe o andar pela velocidade e pela direção de verdade do corpo, e guarda em que ponto do
## passo ele está. O pé acompanha o chão porque o passo só anda o que o corpo andou.

## Só troca de andar quando o outro serve bem melhor: sem isso, troca a cada quadro.
const STEADY: float = 0.18
## Muitas patas: até este ângulo anda de frente, e daí em diante de lado.
const AHEAD: float = PI * 0.25
const AHEAD_SLACK: float = 0.2
const TURN: float = 0.16
const TICK: float = 1.0 / 60.0

## Corpos já criados: cada um começa num ponto diferente do passo.
static var _made: int = 0

var gait: GaitData
## De 0 a 1 dentro do passo.
var phase: float = 0.0
## Quanto o corpo está virado em relação a quem ele encara.
var twist: float = 0.0
var backwards: bool = false

var _gaits: Array[GaitData] = []
var _scale: float = 1.0
var _two_feet: bool = true


func _init(gaits: Array[GaitData], scale: float, two_feet: bool) -> void:
	_gaits = gaits
	_scale = scale
	_two_feet = two_feet
	phase = fposmod(_made * 0.618034, 1.0)
	_made += 1


## `pace` em metros por segundo e `angle` do rumo visto da frente do corpo. `length` diz a duração
## de cada clipe.
func step(pace: float, angle: float, size: float, length: Callable) -> void:
	gait = _best(pace / size, _is_side(angle))
	var goal: float = angle
	if gait.sideways:
		backwards = angle > 0.0
		goal = angle + (-PI * 0.5 if backwards else PI * 0.5)
	elif gait.whole or (_two_feet == false and not _has_side()):
		backwards = false
	else:
		var hips: Dictionary = AgentModel.hip_turn(angle, backwards)
		backwards = hips["backwards"]
		goal = hips["turn"]
	twist = lerp_angle(twist, goal, TURN)
	var share: float = pace / (gait.speed * _scale * size) * TICK / float(length.call(gait.clip))
	phase = fposmod(phase + (-share if backwards else share), 1.0)


## Parado, o corpo volta a ficar de frente para quem encara.
func rest() -> void:
	gait = null
	twist = lerp_angle(twist, 0.0, TURN)


## Quantas vezes mais rápido que o normal o passo roda nesta velocidade.
func rate(pace: float) -> float:
	return pace / (gait.speed * _scale) if gait else 0.0


func _has_side() -> bool:
	return _gaits.any(func(one: GaitData) -> bool: return one.sideways)


func _is_side(angle: float) -> bool:
	if not _has_side():
		return false
	var slack: float = AHEAD_SLACK if gait and gait.sideways else 0.0
	return absf(angle) > AHEAD - slack and absf(angle) < PI - AHEAD + slack


func _best(pace: float, sideways: bool) -> GaitData:
	var best: GaitData = null
	var least: float = INF
	for one: GaitData in _gaits:
		if one.sideways != sideways:
			continue
		var miss: float = absf(log(maxf(pace, 0.01) / (one.speed * _scale)))
		if one == gait:
			miss -= STEADY
		if miss < least:
			best = one
			least = miss
	return best
