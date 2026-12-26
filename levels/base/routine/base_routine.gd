class_name BaseRoutine
extends Node3D
## A rotina de quem está de folga na base: sorteia os acontecimentos, escolhe quem entra em cada um
## e repõe quem foi embora. Só enfeite: não tem corpo sólido nem mexe na run. Conta em quadros das
## regras e sorteia com o dado dela, então no online as duas máquinas veem a mesma cena juntas.

signal began(id: StringName, tick: int)
signal over(id: StringName, tick: int)

const RULES: BaseRoutineData = preload("res://data/base_routine.tres")
const SCRIPTS: Dictionary[StringName, GDScript] = {
	&"vomit": preload("res://levels/base/routine/events/vomit_event.gd"),
	&"leave": preload("res://levels/base/routine/events/leave_event.gd"),
	&"fight": preload("res://levels/base/routine/events/fight_event.gd"),
	&"nap": preload("res://levels/base/routine/events/nap_event.gd"),
	&"toast": preload("res://levels/base/routine/events/toast_event.gd"),
	&"dance": preload("res://levels/base/routine/events/dance_event.gd"),
	&"washroom": preload("res://levels/base/routine/events/wash_event.gd"),
}
## Nomes dos que não são sorteados.
const CLEANING: StringName = &"cleaning"
const ARRIVAL: StringName = &"arrival"
## Dentro do elevador, a partir do meio da porta: as vagas, para dois não ficarem no mesmo lugar.
const CAB: Vector3 = Vector3(0.0, 0.0, -0.33)
const CAB_SPOTS: Array[float] = [0.45, -0.45, 1.1, -1.1]
const CAB_FRONT: float = 1.35
## Um pouco mais que o alcance da porta do elevador: com alguém perto ela não fecha.
const DOOR_REACH: float = 3.4
const LETTERS: String = "BCDEFG"
## Dois acontecimentos no chão guardam esta distância, em metros.
const APART: float = 1.7
const SPOT_TRIES: int = 48
## Ninguém para na passagem do bar para o Hall, em metros.
const DOORWAY: float = 2.4
## Nem começa uma cena em cima de quem joga.
const FROM_PLAYER: float = 1.8

var rules: BaseRoutineData = RULES
var ways: Walkways
var stage: RoutineStage
var chores: Chores
var rng: RandomNumberGenerator
var tick: int = 0
var running: Array[RoutineEvent] = []

var _base: HomeBase
var _player: AgentCube
var _draw: EventDraw
var _events: Array[BaseEventData] = []
var _regulars: Array[Patron] = []
var _bar: BaseRoom
var _doorway: Vector3 = Vector3.ZERO
var _elevator: Vector3 = Vector3.ZERO
var _cab: int = 0
var _openers: PackedVector3Array = []
var _openers_tick: int = -1
## Quando cada lugar vago volta a ter dono.
var _back_at: Dictionary[Patron, int] = {}


func setup(base: HomeBase, map: Node, player: AgentCube, patrons: Array[Patron]) -> BaseRoutine:
	name = "Routine"
	# Depois de todo mundo: o dado dela sai do sorteio geral quando ninguém mais vai usá-lo no quadro.
	process_physics_priority = 1000
	_base = base
	_player = player
	_events = BaseEventData.load_all()
	_bar = base.room_named(&"Bar")
	_doorway = (_bar.get_node("Look/Door") as Node3D).global_position
	_elevator = (base.room_named(&"Exit").get_node("Look/Door") as Node3D).global_position
	_elevator.y = 0.0
	for who: Patron in patrons:
		if _is_regular(who):
			_regulars.append(who)
			who.toasted.connect(_on_toast)
	ways = Walkways.new(base, _elevator + Vector3(0.0, 0.0, CAB_FRONT))
	stage = RoutineStage.new().setup(map, patrons)
	add_child(stage)
	chores = Chores.new(self, base.rooms)
	return self


## Troca os números e a semente. Serve ao teste e à medida.
func use(events: Array[BaseEventData], new_rules: BaseRoutineData, seed_number: int) -> void:
	_events = events
	rules = new_rules
	rng = RandomNumberGenerator.new()
	rng.seed = seed_number
	_draw = EventDraw.new(_events, rules, rng)
	tick = 0
	_openers_tick = -1


func _physics_process(_delta: float) -> void:
	# Título, menu e balcão param o jogador: a folga espera junto.
	if not rules.is_on or not _player.can_process():
		return
	if rng == null:
		rng = SimClock.dice()
		_draw = EventDraw.new(_events, rules, rng)
	step()


## Um quadro das regras.
func step() -> void:
	tick += 1
	for event: RoutineEvent in running.duplicate():
		if event.step():
			_finish(event)
	chores.dry()
	_refill()
	for data: BaseEventData in _draw.draw(tick):
		if start(data):
			_draw.began(data.id)


func _process(delta: float) -> void:
	if running.is_empty():
		return
	var part: float = Engine.get_physics_interpolation_fraction()
	var people: PackedVector3Array = []
	for event: RoutineEvent in running:
		# Fora da tela ninguém precisa desviar de quem joga.
		if people.is_empty() and event.is_seen():
			people = _base.people()
		event.show(part, delta, people)


## Começa este acontecimento agora, se houver quem o faça.
func start(data: BaseEventData) -> bool:
	return run(SCRIPTS[data.id].new() as RoutineEvent, data)


## O mesmo para os que não são sorteados: a faxina e quem chega.
func run(event: RoutineEvent, data: BaseEventData = null) -> bool:
	if not event.start(self, data):
		return false
	running.append(event)
	began.emit(_name_of(event), tick)
	return true


## Os pés de todos que abrem portas: quem joga e quem anda de folga.
func feet() -> PackedVector3Array:
	var found: PackedVector3Array = _base.people()
	found.append_array(openers())
	return found


## Os pés de quem anda de folga e abre portas.
func openers() -> PackedVector3Array:
	if _openers_tick != tick:
		_openers_tick = tick
		_openers.clear()
		for event: RoutineEvent in running:
			_openers.append_array(event.openers())
	return _openers


## Quem está no lugar dele, sem fazer nada de especial, e serve para o papel.
func idle(fits: Callable = Callable()) -> Array[Patron]:
	var found: Array[Patron] = []
	for who: Patron in _regulars:
		if who.is_busy or who.is_away or (fits.is_valid() and not fits.call(who)):
			continue
		found.append(who)
	return found


func pick(from: Array[Patron]) -> Patron:
	return from[rng.randi_range(0, from.size() - 1)] if from else null


func in_bar(who: Patron) -> bool:
	return _bar.holds(who.global_position)


func can_go_out() -> bool:
	var out: int = _back_at.size()
	for event: RoutineEvent in running:
		out += int(event.takes_out)
	return out < rules.max_people_out


## Um pedaço de chão livre no bar, entre `near` e `far` metros de `around`, com `room` em volta.
func free_spot(around: Vector3, near: float, far: float, room: float) -> Vector3:
	for i: int in SPOT_TRIES:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, rng.randf() * TAU)
		var spot: Vector3 = around + way * rng.randf_range(near, far)
		spot.y = 0.0
		if is_free(spot, room):
			return spot
	return Vector3.INF


func is_free(spot: Vector3, room: float) -> bool:
	if not _bar.holds(spot, -room) or not ways.is_floor(spot) or ways.room_at(spot) < room:
		return false
	return ways.is_seen(spot) and not _is_taken(spot)


## Porta, quem joga, outra cena ou sujeira perto demais.
func _is_taken(spot: Vector3) -> bool:
	if _doorway.distance_to(spot) < DOORWAY:
		return true
	var near: Callable = func(at: Vector3, far: float) -> bool: return at.distance_to(spot) < far
	for who: Vector3 in _base.people():
		if near.call(who, FROM_PLAYER):
			return true
	for event: RoutineEvent in running:
		if event.place.is_finite() and near.call(event.place, APART):
			return true
	return chores.puddles.any(
		func(puddle: Puddle) -> bool: return near.call(puddle.global_position, APART * 0.7)
	)


func elevator() -> Vector3:
	return _elevator


func next_cab() -> Vector3:
	_cab = (_cab + 1) % CAB_SPOTS.size()
	return _elevator + CAB + Vector3(CAB_SPOTS[_cab], 0.0, 0.0)


func front_of(cab: Vector3) -> Vector3:
	return cab + Vector3(0.0, 0.0, CAB_FRONT)


## O lugar fica vago, e alguém vem ocupá-lo daqui a pouco.
func vacate(who: Patron) -> void:
	who.is_away = true
	var wait: float = rng.randf_range(rules.empty_seat_seconds.x, rules.empty_seat_seconds.y)
	_back_at[who] = tick + EventDraw.ticks_of(wait)


## Um número que ninguém está usando na base.
func new_tag(old: String) -> String:
	var used: Array[String] = [old, _player.tag]
	for who: Patron in _regulars:
		used.append(who.tag)
	var free: Array[String] = []
	for letter: String in LETTERS:
		for number: int in range(1, 6):
			if not "%d%s" % [number, letter] in used:
				free.append("%d%s" % [number, letter])
	return free[rng.randi_range(0, free.size() - 1)]


## Uma pia que ninguém vai usar: qualquer uma das três.
func sink() -> Node3D:
	var room: BaseRoom = _base.room_named(&"Washroom")
	var which: String = ["Sink", "Sink2", "Sink3"][rng.randi_range(0, 2)]
	return room.get_node("Look/" + which) as Node3D


func _is_regular(who: Patron) -> bool:
	return who.activity != Patron.Activity.BARTEND and not who.plays() and in_bar(who)


func _finish(event: RoutineEvent) -> void:
	running.erase(event)
	if event.data:
		_draw.ended(event.data, tick)
	over.emit(_name_of(event), tick)


func _name_of(event: RoutineEvent) -> StringName:
	if event.data:
		return event.data.id
	return CLEANING if event is CleanEvent else ARRIVAL


func _refill() -> void:
	for who: Patron in _back_at.keys():
		if tick >= _back_at[who] and run(ArriveEvent.new().aim(who)):
			_back_at.erase(who)


func _on_toast(seconds: float) -> void:
	for event: RoutineEvent in running:
		event.pause(EventDraw.ticks_of(seconds))
