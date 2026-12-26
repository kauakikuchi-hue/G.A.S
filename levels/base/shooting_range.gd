class_name ShootingRange
extends Node3D
## O estande: atrás do balcão a arma funciona; fora dali o agente volta a andar desarmado, com as
## balas que tinha. O primeiro alvo derrubado abre uma rodada, e o placar guarda a melhor.

const BEST: StringName = &"range_best"
const ROUND_SECONDS: int = 30
const ROUND_FRAMES: int = ROUND_SECONDS * 60

## Onde se atira: canto e tamanho no chão, contados deste nó.
@export var zone: Rect2 = Rect2()
@export var targets: Array[RangeTarget] = []
@export var hits_text: Label3D
@export var time_text: Label3D
@export var best_text: Label3D

var _hits: int = 0
var _left: int = 0
## Balas de cada agente antes de entrar, pelo id dele: pente e reserva.
var _armed: Dictionary[int, Vector2i] = {}


func _ready() -> void:
	for target: RangeTarget in targets:
		target.fell.connect(_score)
	_write()


func hits() -> int:
	return _hits


## O meio do lugar de atirar.
func middle() -> Vector3:
	var at: Vector2 = zone.get_center()
	return to_global(Vector3(at.x, 0.0, at.y))


func _physics_process(_delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(ShopFront.CROWD):
		var agent: AgentCube = node as AgentCube
		if agent:
			_check(agent)
	if _left > 0:
		_left -= 1
		if _left == 0:
			end_round()
		elif _left % 60 == 0:
			_write()


## Fecha a rodada e guarda o resultado, se for o melhor.
func end_round() -> void:
	_left = 0
	if _hits > TrophyBook.count(BEST):
		TrophyBook.reach(BEST, _hits)
		TrophyBook.save()
		Sfx.once(self, &"code_ok", -8.0)
	_write()


func _score() -> void:
	if _left == 0:
		_left = ROUND_FRAMES
		_hits = 0
	_hits += 1
	_write()


func _write() -> void:
	if hits_text == null:
		return
	hits_text.text = str(_hits)
	time_text.text = str(ceili(_left / 60.0))
	best_text.text = str(TrophyBook.count(BEST))


func _check(agent: AgentCube) -> void:
	var at: Vector3 = to_local(agent.global_position)
	var inside: bool = zone.has_point(Vector2(at.x, at.z))
	var id: int = agent.get_instance_id()
	var shot: AgentShot = agent.get_node("Shot") as AgentShot
	if inside and not _armed.has(id):
		_armed[id] = Vector2i(shot.magazine.rounds, shot.magazine.reserve)
		# Bala perdida não fere colega: na base ninguém luta.
		agent.damageable.shielded = true
		_set_armed(agent, true)
	elif not inside and _armed.has(id):
		shot.cancel()
		shot.interrupt_reload()
		shot.magazine.rounds = _armed[id].x
		shot.magazine.reserve = _armed[id].y
		_armed.erase(id)
		_set_armed(agent, false)
	elif inside and shot.magazine.reserve == 0:
		shot.refill_reserve()


func _set_armed(agent: AgentCube, on: bool) -> void:
	for id: String in ["Shot", "AimMarker"]:
		agent.get_node(id).process_mode = (
			Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
		)
	(agent.get_node("AimMarker") as Node3D).visible = on
