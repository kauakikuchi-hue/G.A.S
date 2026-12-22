class_name Lockstep
extends RefCounted
## Junta os comandos de todos, quadro a quadro. O host fecha um pacote por quadro, e cada
## máquina só joga o quadro depois de ter o pacote dele: assim todas mostram a mesma luta.
## Aqui não há rede: só a conta de quem já mandou o quê.

const SLOTS: int = 5
## Um byte de quem saiu e um comando por lugar.
const BUNDLE: int = 1 + SLOTS * PilotFrame.SIZE
## Quantos quadros vão no mesmo envio, no máximo.
const MAX_BATCH: int = 20
## Comando mais adiantado que isto é lixo.
const MAX_AHEAD: int = 240
const KEEP: int = 600

var is_host: bool = false
var delay: int = 4
## Lugares de quem está jogando; no host, some daqui quem saiu.
var slots: Array[int] = [0]
## Primeiro quadro que ainda não tem pacote.
var next_bundle: int = 0
## Por lugar, o primeiro quadro cujo comando ainda não chegou.
var next_input: Dictionary[int, int] = {}

var _bundles: Dictionary[int, PackedByteArray] = {}
var _inputs: Dictionary[int, Dictionary] = {}
var _leaving: int = 0


func setup(host: bool, new_slots: Array[int], new_delay: int) -> void:
	is_host = host
	slots = new_slots.duplicate()
	delay = new_delay
	for slot: int in slots:
		_inputs[slot] = {}
		next_input[slot] = delay
	var empty: PackedByteArray = PackedByteArray()
	empty.resize(BUNDLE)
	for tick: int in delay:
		_bundles[tick] = empty
	next_bundle = delay


func has(tick: int) -> bool:
	return tick < next_bundle and _bundles.has(tick)


func bundle(tick: int) -> PackedByteArray:
	return _bundles[tick]


func frame_of(tick: int, slot: int) -> PilotFrame:
	return PilotFrame.unpack(_bundles[tick], 1 + slot * PilotFrame.SIZE)


## Lugares que deixam a partida neste quadro.
func leaving(tick: int) -> Array[int]:
	var gone: Array[int] = []
	for slot: int in range(1, SLOTS):
		if _bundles[tick][0] >> slot & 1:
			gone.append(slot)
	return gone


func add_input(slot: int, tick: int, data: PackedByteArray) -> void:
	if not _inputs.has(slot) or data.size() != PilotFrame.SIZE:
		return
	if tick != next_input[slot] or tick > next_bundle + MAX_AHEAD:
		return
	_inputs[slot][tick] = data
	next_input[slot] = tick + 1
	if is_host:
		_close_bundles()


## O comando local que ainda precisa ser enviado, a partir de `tick`.
func inputs_from(slot: int, tick: int) -> Array[PackedByteArray]:
	var list: Array[PackedByteArray] = []
	while list.size() < MAX_BATCH and _inputs[slot].has(tick + list.size()):
		list.append(_inputs[slot][tick + list.size()])
	return list


func bundles_from(tick: int) -> Array[PackedByteArray]:
	var list: Array[PackedByteArray] = []
	while list.size() < MAX_BATCH and has(tick + list.size()):
		list.append(_bundles[tick + list.size()])
	return list


## Pacote vindo do host.
func add_bundle(tick: int, data: PackedByteArray) -> void:
	if is_host or data.size() != BUNDLE or tick != next_bundle:
		return
	_bundles[tick] = data
	next_bundle = tick + 1


## Host: este lugar saiu; o próximo pacote avisa a todos no mesmo quadro.
func drop(slot: int) -> void:
	if slot == 0 or slot not in slots:
		return
	slots.erase(slot)
	_inputs.erase(slot)
	_leaving |= 1 << slot
	_close_bundles()


func forget_before(tick: int) -> void:
	_bundles.erase(tick - KEEP)
	for slot: int in _inputs:
		_inputs[slot].erase(tick - KEEP)


func _close_bundles() -> void:
	while slots.all(func(slot: int) -> bool: return next_input[slot] > next_bundle):
		var data: PackedByteArray = PackedByteArray([_leaving])
		_leaving = 0
		var empty: PackedByteArray = PackedByteArray()
		empty.resize(PilotFrame.SIZE)
		for slot: int in SLOTS:
			data.append_array(_inputs[slot][next_bundle] if slot in slots else empty)
		_bundles[next_bundle] = data
		next_bundle += 1
