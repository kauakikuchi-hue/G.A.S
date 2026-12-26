class_name FloorPlan
extends RefCounted
## Sorteia a ordem e as ligações das salas de um andar: caminho principal até a saída, ramos
## com loot e atalhos que voltam. Só contas, para testar sem cena.

const GRID: Vector2i = Vector2i(5, 3)
const SIDES: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP]
const SHORTCUTS: int = 2
## Portas que um atalho precisa economizar para valer a pena.
const SHORTCUT_GAIN: int = 3

var rooms: Dictionary[Vector2i, FloorRoom] = {}
var links: Array[FloorLink] = []
var start: Vector2i = Vector2i.ZERO
var exit: Vector2i = Vector2i.ZERO

var _rng: RandomNumberGenerator
## Desenhos que ainda não saíram, pelo número.
var _bag: Array[int] = []
var _halls: Array[int] = []


## `features` vai para salas diferentes, as mais afastadas do caminho primeiro.
static func make(
	rng: RandomNumberGenerator, size: int, features: Array[StringName], locked: bool
) -> FloorPlan:
	var plan: FloorPlan = FloorPlan.new()
	plan._rng = rng
	plan._walk_main()
	plan._add_branches(size)
	plan._add_shortcuts()
	if locked:
		plan._lock_main()
	plan._place(features, locked)
	plan._pick_layouts()
	plan._draw_prizes()
	return plan


func link_between(a: Vector2i, b: Vector2i) -> FloorLink:
	for link: FloorLink in links:
		if link.joins(a) and link.joins(b):
			return link
	return null


func neighbors(cell: Vector2i) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	for link: FloorLink in links:
		if link.joins(cell):
			found.append(link.other(cell))
	return found


## Salas aonde dá para chegar a pé desde a entrada. Porta trancada só passa com `has_key`.
func reachable(has_key: bool) -> Array[Vector2i]:
	var seen: Array[Vector2i] = [start]
	var at: int = 0
	while at < seen.size():
		for link: FloorLink in links:
			if not link.joins(seen[at]) or seen.has(link.other(seen[at])):
				continue
			if link.kind == FloorLink.Kind.LOCKED and not has_key:
				continue
			if link.kind == FloorLink.Kind.SHORTCUT and seen[at] != link.to:
				continue
			seen.append(link.other(seen[at]))
		at += 1
	return seen


## A regra do andar: a chave está antes da porta e, com ela, chega-se a todas as salas.
func can_finish() -> bool:
	var before: Array[Vector2i] = reachable(false)
	var has_lock: bool = false
	for link: FloorLink in links:
		has_lock = has_lock or link.kind == FloorLink.Kind.LOCKED
	if has_lock:
		var key: FloorRoom = room_with(&"key")
		if key == null or not before.has(key.cell):
			return false
	return reachable(true).size() == rooms.size()


func room_with(feature: StringName) -> FloorRoom:
	for room: FloorRoom in rooms.values():
		if room.feature == feature:
			return room
	return null


func _walk_main() -> void:
	var at: Vector2i = Vector2i(0, _rng.randi_range(0, GRID.y - 1))
	start = at
	_add_room(at, 0, true).kind = FloorRoom.Kind.START
	while at.x < GRID.x - 1:
		var ways: Array[Vector2i] = [Vector2i.RIGHT]
		for side: Vector2i in [Vector2i.UP, Vector2i.DOWN]:
			# Só sobe ou desce uma vez por coluna, para o caminho não se enrolar.
			var lone: bool = not rooms.has(at + Vector2i.UP) and not rooms.has(at + Vector2i.DOWN)
			if at.x > 0 and lone and _is_free(at + side):
				ways.append(side)
		var next: Vector2i = at + ways[_rng.randi_range(0, ways.size() - 1)]
		_connect(at, next, true)
		at = next
	exit = at
	rooms[at].kind = FloorRoom.Kind.EXIT


func _add_branches(size: int) -> void:
	while rooms.size() < size:
		var spots: Array[Array] = []
		for cell: Vector2i in rooms:
			if cell == exit:
				continue
			for side: Vector2i in SIDES:
				if _is_free(cell + side):
					spots.append([cell, cell + side])
		if spots.is_empty():
			return
		var pick: Array = spots[_rng.randi_range(0, spots.size() - 1)]
		_connect(pick[0], pick[1], false)


func _add_shortcuts() -> void:
	var pairs: Array[FloorLink] = []
	for cell: Vector2i in rooms:
		for side: Vector2i in [Vector2i.RIGHT, Vector2i.DOWN]:
			var next: Vector2i = cell + side
			if not rooms.has(next) or exit in [cell, next] or link_between(cell, next):
				continue
			if absi(rooms[cell].depth - rooms[next].depth) < SHORTCUT_GAIN:
				continue
			pairs.append(_link(cell, next, FloorLink.Kind.SHORTCUT))
	pairs.sort_custom(func(a: FloorLink, b: FloorLink) -> bool: return _gain(a) > _gain(b))
	links.append_array(pairs.slice(0, SHORTCUTS))


func _gain(link: FloorLink) -> int:
	return rooms[link.to].depth - rooms[link.from].depth


## Tranca uma porta do meio do caminho principal.
func _lock_main() -> void:
	var middle: Array[FloorLink] = []
	for link: FloorLink in links:
		if rooms[link.from].on_main and rooms[link.to].on_main and rooms[link.from].depth >= 2:
			if link.kind == FloorLink.Kind.OPEN:
				middle.append(link)
	middle[_rng.randi_range(0, middle.size() - 1)].kind = FloorLink.Kind.LOCKED


func _place(features: Array[StringName], locked: bool) -> void:
	var before: Array[Vector2i] = reachable(false)
	var free: Array[FloorRoom] = []
	for room: FloorRoom in rooms.values():
		if room.kind == FloorRoom.Kind.ROOM:
			free.append(room)
	_shuffle(free)
	free.sort_custom(
		func(a: FloorRoom, b: FloorRoom) -> bool: return int(a.on_main) < int(b.on_main)
	)
	if locked:
		for room: FloorRoom in free:
			if before.has(room.cell):
				room.feature = &"key"
				free.erase(room)
				break
	for feature: StringName in features:
		if free.is_empty():
			return
		(free.pop_front() as FloorRoom).feature = feature


func _pick_layouts() -> void:
	for room: FloorRoom in rooms.values():
		# Sala comum do caminho vira corredor de vez em quando.
		var plain: bool = room.kind == FloorRoom.Kind.ROOM and room.feature == &""
		if plain and room.on_main and room.depth % 2 == 1:
			room.kind = FloorRoom.Kind.HALL
		room.number = _draw_number(room.kind)
		var raw: PackedStringArray = RoomLayouts.of_kind(room.kind)[room.number]
		room.layout = RoomLayouts.turned(raw, _rng.randi_range(0, 3), _rng.randf() < 0.5)


## Cada sala de luta paga alguma coisa; gás, só a quem sai do caminho. Um sorteador à parte, para o
## resto do andar sair igual com ou sem prêmio.
func _draw_prizes() -> void:
	var dice: RandomNumberGenerator = RandomNumberGenerator.new()
	dice.seed = hash(_rng.state)
	for room: FloorRoom in rooms.values():
		if room.kind == FloorRoom.Kind.ROOM or room.kind == FloorRoom.Kind.HALL:
			var last: int = FloorRoom.Prize.HEAL if room.on_main else FloorRoom.Prize.GAS
			room.prize = dice.randi_range(FloorRoom.Prize.MONEY, last) as FloorRoom.Prize


## Tira de um saco, para nenhuma sala repetir antes de todas saírem.
func _draw_number(kind: FloorRoom.Kind) -> int:
	match kind:
		FloorRoom.Kind.START:
			return 0
		FloorRoom.Kind.EXIT:
			return _rng.randi_range(0, RoomLayouts.EXIT.size() - 1)
		FloorRoom.Kind.HALL:
			if _halls.is_empty():
				_halls.assign(range(RoomLayouts.HALLS.size()))
			return _halls.pop_at(_rng.randi_range(0, _halls.size() - 1))
	if _bag.is_empty():
		_bag.assign(range(RoomLayouts.ROOMS.size()))
	return _bag.pop_at(_rng.randi_range(0, _bag.size() - 1))


func _is_free(cell: Vector2i) -> bool:
	return Rect2i(Vector2i.ZERO, GRID).has_point(cell) and not rooms.has(cell)


func _connect(from: Vector2i, to: Vector2i, main: bool) -> void:
	_add_room(to, rooms[from].depth + 1, main)
	links.append(_link(from, to, FloorLink.Kind.OPEN))


func _add_room(cell: Vector2i, depth: int, main: bool) -> FloorRoom:
	var room: FloorRoom = FloorRoom.new()
	room.cell = cell
	room.depth = depth
	room.on_main = main
	rooms[cell] = room
	return room


func _link(a: Vector2i, b: Vector2i, kind: FloorLink.Kind) -> FloorLink:
	var link: FloorLink = FloorLink.new()
	var swap: bool = rooms[a].depth > rooms[b].depth
	link.from = b if swap else a
	link.to = a if swap else b
	link.kind = kind
	return link


func _shuffle(list: Array[FloorRoom]) -> void:
	for i: int in range(list.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var held: FloorRoom = list[i]
		list[i] = list[j]
		list[j] = held
