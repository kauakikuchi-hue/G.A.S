class_name Chores
extends RefCounted
## A sujeira no chão e os esfregões da base: quem limpa o quê.

## Sem ninguém para limpar, a poça seca sozinha depois deste tempo, em segundos.
const DRY_SECONDS: float = 75.0
const WIDE: float = 1.25

var puddles: Array[Puddle] = []

var _routine: BaseRoutine
var _mops: Array[Node3D] = []
var _taken: Array[Node3D] = []


func _init(routine: BaseRoutine, rooms: Array[BaseRoom]) -> void:
	_routine = routine
	for room: BaseRoom in rooms:
		var mop: Node3D = room.get_node_or_null("Look/Mop") as Node3D
		if mop:
			_mops.append(mop)


func spill(at: Vector3) -> Puddle:
	var puddle: Puddle = _routine.stage.puddle(at, WIDE, _routine.rng.randf())
	puddle.dries_at = _routine.tick + EventDraw.ticks_of(DRY_SECONDS)
	puddles.append(puddle)
	return puddle


func wipe(puddle: Puddle, seconds: float) -> void:
	puddles.erase(puddle)
	puddle.wipe(seconds)


## Um colega busca o esfregão.
func clean(puddle: Puddle) -> void:
	if puddle in puddles and not puddle.is_claimed:
		puddle.is_claimed = _routine.run(CleanEvent.new().aim(puddle))


func dry() -> void:
	for puddle: Puddle in puddles.duplicate():
		if not puddle.is_claimed and _routine.tick >= puddle.dries_at:
			wipe(puddle, 3.0)


## O esfregão mais perto, andando, que ninguém pegou.
func mop_near(point: Vector3) -> Node3D:
	var best: Node3D = null
	var least: float = INF
	for mop: Node3D in _mops:
		if mop in _taken:
			continue
		var far: float = _routine.ways.walk_between(point, mop.global_position)
		if far < least:
			least = far
			best = mop
	return best


func reserve(mop: Node3D) -> void:
	_taken.append(mop)


func put_back(mop: Node3D) -> void:
	_taken.erase(mop)
	mop.visible = true
