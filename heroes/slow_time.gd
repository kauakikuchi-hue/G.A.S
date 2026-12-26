class_name SlowTime
extends RefCounted
## O mundo lento do Quickstep. Quem fica lento são os corpos, contando quadros, nunca o relógio do
## jogo: assim todas as máquinas do online seguem juntas.

## Um mutante vive um quadro a cada tantos.
const RATE: int = 5
## A equipe só anda mais devagar: mira, tiro e golpe continuam de quem joga.
const AGENT_PACE: float = 0.5

static var _until: int = 0


static func begin(frames: int) -> void:
	_until = SimClock.now() + frames


static func stop() -> void:
	_until = 0


static func is_on() -> bool:
	return SimClock.now() < _until


## Neste quadro os mutantes ficam parados.
static func skips() -> bool:
	return is_on() and SimClock.now() % RATE != 0


## A velocidade dos mutantes, de 0 a 1.
static func rate() -> float:
	return 1.0 / RATE if is_on() else 1.0


## Quanto do próximo quadro deles já passou, para o desenho não andar aos trancos.
static func fraction() -> float:
	return float(SimClock.now() % RATE) / RATE if is_on() else 0.0


static func agent_pace() -> float:
	return AGENT_PACE if is_on() else 1.0
