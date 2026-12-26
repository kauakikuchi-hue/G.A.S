class_name EventDraw
extends RefCounted
## O sorteio dos acontecimentos da base. Conta em quadros das regras e usa um sorteador só dele:
## com a mesma semente e os mesmos quadros, sai a mesma lista em qualquer máquina.

const TICKS: float = 60.0

var _events: Array[BaseEventData] = []
var _rng: RandomNumberGenerator
var _limit: int = 1
var _next: Dictionary[StringName, int] = {}
var _free_at: Dictionary[StringName, int] = {}
var _running: Dictionary[StringName, bool] = {}


func _init(
	events: Array[BaseEventData], rules: BaseRoutineData, rng: RandomNumberGenerator
) -> void:
	_rng = rng
	_limit = rules.max_at_once
	for event: BaseEventData in events:
		if event.is_on:
			_events.append(event)
			_next[event.id] = ticks_of(rules.quiet_seconds_on_arrival + event.draw_every_seconds)


static func ticks_of(seconds: float) -> int:
	return roundi(seconds * TICKS)


## Quem ganhou o sorteio neste quadro. Quem recebe avisa com `began` os que começaram mesmo.
func draw(tick: int) -> Array[BaseEventData]:
	var won: Array[BaseEventData] = []
	for event: BaseEventData in _events:
		if tick < _next[event.id]:
			continue
		_next[event.id] = tick + ticks_of(event.draw_every_seconds)
		# O número sai sempre, tenha vaga ou não: um acontecimento não muda a sorte do outro.
		var luck: float = _rng.randf() * 100.0
		if luck < event.chance_percent and _may_start(event.id, tick, won.size()):
			won.append(event)
	return won


func began(id: StringName) -> void:
	_running[id] = true


func ended(event: BaseEventData, tick: int) -> void:
	_running.erase(event.id)
	_free_at[event.id] = tick + ticks_of(event.rest_seconds)


func _may_start(id: StringName, tick: int, more: int) -> bool:
	return not _running.has(id) and tick >= _free_at.get(id, 0) and _running.size() + more < _limit
