class_name RoutineRole
extends RefCounted
## O papel de um agente num acontecimento: a lista do que ele faz, montada de uma vez no começo.
## Tudo é função do quadro das regras, então as duas máquinas do online veem a mesma cena.

## Do centro do banco ao lugar em pé, em metros, e entre quais quadros do clipe o corpo faz isso.
## Os mesmos números de HOP, em art_source/clube/anim_rotina.py.
const HOP: float = 0.62
const HOP_MOVE: Vector2 = Vector2(8.0, 26.0)
const HOP_TICKS: int = 34
const SIT_TICKS: int = 50
const SWIVEL_TICKS: int = 34
const SWIVEL_TURN: Vector2 = Vector2(5.0, 29.0)
## Metros por volta de cada clipe de andar (STRIDE do gerador, vezes a escala do corpo).
const STRIDES: Dictionary[String, float] = {
	"walk": 0.46 * 1.4,
	"walk_mop": 0.46 * 1.4,
	"stagger": 0.72 * 1.4,
}
## O que não se larga no meio, nem para brindar.
const LOCKED: Array[String] = [
	"hop_off",
	"hop_on",
	"swivel",
	"vomit",
	"wipe",
	"shove",
	"shoved",
	"punch_r",
	"punch_l",
	"hit_r",
	"hit_l",
	"swing",
	"duck",
	"uppercut",
	"knockdown",
	"lying",
	"get_up",
	"sit_sleep",
	"sit_wake",
	"sit_toast",
	"hold_apart",
]
const SWAY: float = 0.16
## Distância que quem anda guarda de quem joga, em metros.
const ASIDE: float = 0.8

var patron: Patron
var ways: Walkways
## Onde o papel está no fim do que já foi montado.
var time: int = 0
var at: Vector3 = Vector3.ZERO
var yaw: float = 0.0
## O papel dele já acabou: o corpo voltou a ser do lugar.
var is_done: bool = false

var _acts: Array[RoleAct] = []
var _now: int = -1
## O último pedaço achado: a cena quase sempre só anda para a frente.
var _cursor: int = 0
## O último lugar calculado, para não refazer a conta no mesmo quadro.
var _spot: Vector3 = Vector3.ZERO
var _spot_tick: float = -1.0
var _played: float = 0.0
var _aside: Vector3 = Vector3.ZERO
var _was_instead: bool = false


func _init(who: Patron, walkways: Walkways) -> void:
	patron = who
	ways = walkways
	at = who.seat_point()
	yaw = who.global_rotation.y


## O giro do agente que olha para `way`. A frente dele é -Z.
static func yaw_to(way: Vector3) -> float:
	return atan2(-way.x, -way.z)


static func ahead(turn: float) -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.UP, turn)


## Toca um clipe parado. Sem `ticks`, uma volta inteira.
func play(clip: String, ticks: int = 0) -> RoleAct:
	var act: RoleAct = RoleAct.new()
	act.from = time
	act.clip = clip
	act.can_pause = not clip in LOCKED
	act.ticks = ticks if ticks > 0 else roundi(patron.clip_seconds(clip) * RoleAct.TICKS)
	act.start = at
	act.stop = at
	act.yaw_start = yaw
	act.yaw_stop = yaw
	_acts.append(act)
	time += act.ticks
	return act


## Toca um clipe enquanto o corpo vai até `to`, entre os quadros de `move`.
func shift(clip: String, to: Vector3, move: Vector2, ticks: int = 0) -> RoleAct:
	var act: RoleAct = play(clip, ticks)
	act.stop = to
	act.move = move
	at = to
	return act


func face(way: float, clip: String = "stand") -> void:
	var angle: float = absf(angle_difference(yaw, way))
	if angle < 0.1:
		return
	var act: RoleAct = play(clip, 8 + roundi(angle * 13.0))
	act.yaw_stop = way
	act.turn = Vector2(0.0, act.ticks)
	yaw = way


func face_point(point: Vector3, clip: String = "stand") -> void:
	face(yaw_to(point - at), clip)


## Vira no banco para o lado de `way`.
func swivel(way: float) -> void:
	if absf(angle_difference(yaw, way)) < 0.12:
		return
	var act: RoleAct = play("swivel", SWIVEL_TICKS)
	act.yaw_stop = way
	act.turn = SWIVEL_TURN
	yaw = way


## Sai do lugar para ir a `goal`. Quem já está em pé só sai andando.
func leave_seat(goal: Vector3) -> void:
	if not patron.seated:
		return
	var exit: Vector3 = ways.exit_of(at, yaw, goal)
	if not exit.is_finite():
		exit = Vector3(at.x, 0.0, at.z) - ahead(yaw) * HOP
	swivel(yaw_to(exit - Vector3(at.x, 0.0, at.z)))
	shift("hop_off", exit, HOP_MOVE, HOP_TICKS)


func walk_to(goal: Vector3, clip: String = "walk", speed: float = 0.95) -> void:
	var corners: PackedVector3Array = ways.route(at, goal)
	if corners.size() < 2:
		corners = [at, goal]
	walk_along(corners, clip, speed)


func walk_along(corners: PackedVector3Array, clip: String = "walk", speed: float = 0.95) -> void:
	var is_drunk: bool = clip == "stagger"
	var path: WalkPath = WalkPath.new(corners, SWAY if is_drunk else 0.0)
	if path.length < 0.05:
		return
	face(path.yaw_at(0.0), "sway" if is_drunk else "stand")
	var act: RoleAct = play(clip, RoleAct.ticks_to_walk(path.length, speed))
	act.path = path
	act.stride = STRIDES[clip] / patron.clip_seconds(clip)
	act.is_drunk = is_drunk
	at = path.at(path.length)
	yaw = path.yaw_at(path.length)


## Volta ao próprio lugar, por onde o caminho for mais curto, e senta.
func take_seat(clip: String = "walk", speed: float = 0.95) -> void:
	var home: Vector3 = patron.seat_point()
	var turn: float = patron.global_rotation.y
	if not patron.seated:
		walk_to(home, clip, speed)
		face(turn)
		return
	var floor_home: Vector3 = Vector3(home.x, 0.0, home.z)
	var exit: Vector3 = ways.exit_of(home, turn, at)
	if not exit.is_finite():
		exit = floor_home - ahead(turn) * HOP
	walk_to(exit, clip, speed)
	face(yaw_to(exit - floor_home))
	shift("hop_on", home, HOP_MOVE, SIT_TICKS)
	swivel(turn)


## Espera, no lugar, até o quadro `until`.
func wait_until(until: int, clip: String = "stand") -> void:
	if until > time:
		play(clip, until - time)


## Quem está neste quadro, ou nulo antes do começo do papel.
func act_at(tick: float) -> RoleAct:
	if _acts.is_empty() or tick < _acts[0].from:
		return null
	if _cursor >= _acts.size() or tick < _acts[_cursor].from:
		_cursor = 0
	while _cursor + 1 < _acts.size() and tick >= _acts[_cursor + 1].from:
		_cursor += 1
	return _acts[_cursor]


func place_at(tick: float) -> Vector3:
	if tick != _spot_tick:
		var act: RoleAct = act_at(tick)
		_spot = act.place(tick - act.from) if act else patron.seat_point()
		_spot_tick = tick
	return _spot


## Põe o corpo onde ele está neste quadro. `instead` é o que se faz com a cena parada.
func show(tick: float, delta: float, people: PackedVector3Array, instead: String = "") -> void:
	if not patron.on_screen:
		# Fora da tela basta saber onde ele está; o clipe se acerta quando ele aparece.
		patron.drift(place_at(ceilf(tick)))
		return
	var act: RoleAct = act_at(tick)
	if act == null:
		return
	var index: int = _cursor
	var time_in: float = minf(tick - act.from, act.ticks)
	var clip_time: float = act.clip_time(time_in)
	# Quem para para brindar retoma o clipe do ponto em que estava.
	if index != _now or (_was_instead and not instead):
		_now = index
		_played = 0.0
	_was_instead = instead != ""
	var step: float = maxf(clip_time - _played, 0.0)
	_played = maxf(clip_time, _played)
	var spot: Vector3 = act.place(time_in)
	_step_aside(spot, act.path != null, people, delta)
	if instead:
		patron.play_part(instead, delta, spot + _aside, act.yaw(time_in))
	else:
		patron.play_part(act.clip, step, spot + _aside, act.yaw(time_in))


## Quem anda contorna quem joga. É só na tela: a hora de chegar não muda.
func _step_aside(spot: Vector3, walks: bool, people: PackedVector3Array, delta: float) -> void:
	var wanted: Vector3 = Vector3.ZERO
	if not walks and _aside.is_zero_approx():
		return
	if walks:
		for who: Vector3 in people:
			var away: Vector3 = spot - who
			away.y = 0.0
			var far: float = away.length()
			if far < ASIDE and far > 0.01:
				wanted += away / far * (ASIDE - far)
	_aside = _aside.lerp(wanted, 1.0 - exp(-7.0 * delta))
