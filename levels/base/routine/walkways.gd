class_name Walkways
extends RefCounted
## Por onde dá para andar na base. Lê as caixas de colisão das salas uma vez, sem usar a física:
## quem está de folga desvia dos móveis sem ter corpo sólido.

const CELL: float = 0.25
## Quantas casas em volta procura chão livre.
const NEARBY: int = 5
## Meio corpo, e a folga que o caminho prefere guardar dos móveis.
const BODY: float = 0.27
const ROOMY: float = 0.6
const TIGHT_COST: float = 3.0
## Até quantas casas adiante procura uma reta.
const AHEAD: int = 26
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]
const EXITS: int = 16
## Do assunto para a câmera do jogo, no chão.
const CAMERA_SIDE: Vector3 = Vector3(0.7071, 0.0, 0.7071)
## Quanto o corpo de quem desce do banco pode chegar perto dos vizinhos.
const EXIT_BODY: float = 0.17

var _grid: AStarGrid2D = AStarGrid2D.new()
## Cada caixa: meio, metade do tamanho e o giro dela.
var _middles: PackedVector2Array = []
var _halves: PackedVector2Array = []
var _turns: PackedFloat32Array = []


## `door` é um ponto por onde todos passam: só vale o chão que chega até ele.
func _init(base: Node3D, door: Vector3) -> void:
	var floors: Array[Rect2] = []
	for node: Node in base.find_children("*", "CollisionShape3D", true, false):
		var shape: CollisionShape3D = node as CollisionShape3D
		var box: BoxShape3D = shape.shape as BoxShape3D
		if box == null or not shape.get_parent() is StaticBody3D:
			continue
		var at: Vector3 = shape.global_position
		var half: Vector2 = Vector2(box.size.x, box.size.z) * 0.5
		if at.y + box.size.y * 0.5 < 0.05:
			floors.append(Rect2(Vector2(at.x, at.z) - half, half * 2.0))
			continue
		_middles.append(Vector2(at.x, at.z))
		_halves.append(half)
		_turns.append(shape.global_rotation.y)
	_draw_grid(floors)
	_close_islands(door)


## Do ponto até a caixa mais próxima, em metros; negativo é dentro. `skip` é o próprio banco.
func room_at(point: Vector3, skip: Vector3 = Vector3.INF) -> float:
	var here: Vector2 = Vector2(point.x, point.z)
	var own: Vector2 = Vector2(skip.x, skip.z)
	var best: float = 9.0
	for i: int in _middles.size():
		if here.distance_squared_to(_middles[i]) > 81.0 or _middles[i].distance_to(own) < 0.05:
			continue
		best = minf(best, _gap(i, here))
	return best


func is_floor(point: Vector3) -> bool:
	var cell: Vector2i = _cell(point)
	return _grid.is_in_boundsv(cell) and not _grid.is_point_solid(cell)


## Se nada tapa este pedaço de chão para a câmera do jogo, que olha sempre do mesmo lado.
func is_seen(point: Vector3) -> bool:
	for far: float in [0.45, 0.9]:
		if room_at(point + CAMERA_SIDE * far) < 0.12:
			return false
	return true


## O chão livre mais perto deste ponto: onde se para para usar um objeto.
func stand_by(point: Vector3) -> Vector3:
	return _point(_open_near(point))


## O caminho entre dois lugares, com as quinas. Vazio se não há como chegar.
func route(from: Vector3, to: Vector3) -> PackedVector3Array:
	var start: Vector2i = _open_near(from)
	var goal: Vector2i = _open_near(to)
	var cells: Array[Vector2i] = _grid.get_id_path(start, goal)
	if cells.is_empty():
		push_error("Sem caminho de %s a %s" % [from, to])
		return []
	if cells.size() == 1:
		return [from, to]
	var corners: PackedVector3Array = [from]
	var here: int = 0
	while here < cells.size() - 1:
		var next: int = _farthest(cells, here)
		here = next
		corners.append(_point(cells[here]))
	corners[corners.size() - 1] = to
	# As pontas ficam fora da casa: a reta delas não pode raspar num banco vizinho.
	if not _is_clear(corners[-2], to):
		corners.insert(corners.size() - 1, _point(goal))
	if not _is_clear(from, corners[1]):
		corners.insert(1, _point(start))
	return corners


## Quantos metros se anda de um lugar ao outro.
func walk_between(from: Vector3, to: Vector3) -> float:
	var corners: PackedVector3Array = route(from, to)
	var far: float = 0.0
	for i: int in range(1, corners.size()):
		far += corners[i].distance_to(corners[i - 1])
	return far


## Para que lado descer deste banco para ir até `goal`: o lugar em pé, ao lado dele.
func exit_of(seat: Vector3, facing: float, goal: Vector3) -> Vector3:
	var best: Vector3 = Vector3.INF
	var least: float = INF
	for i: int in EXITS:
		var way: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, TAU * i / EXITS)
		var spot: Vector3 = Vector3(seat.x, 0.0, seat.z) + way * RoutineRole.HOP
		if room_at(spot, seat) < EXIT_BODY or not _has_open_near(spot):
			continue
		var turn: float = absf(angle_difference(facing, RoutineRole.yaw_to(way)))
		var cost: float = spot.distance_to(goal) + turn * 0.35
		if cost < least:
			least = cost
			best = spot
	return best


## O começo e o fim ficam encostados no banco de quem anda, e isso não conta.
func _is_clear(from: Vector3, to: Vector3) -> bool:
	var far: float = from.distance_to(to)
	for i: int in range(1, floori(far / WalkPath.STEP)):
		var at: Vector3 = from.move_toward(to, i * WalkPath.STEP)
		if room_at(at) < minf(EXIT_BODY, minf(room_at(from), room_at(to))):
			return false
	return true


func _gap(i: int, here: Vector2) -> float:
	# O giro do mundo em volta de Y é o contrário do giro no plano xz.
	var local: Vector2 = (here - _middles[i]).rotated(_turns[i]).abs() - _halves[i]
	return (
		Vector2(maxf(local.x, 0.0), maxf(local.y, 0.0)).length() + minf(maxf(local.x, local.y), 0.0)
	)


func _draw_grid(floors: Array[Rect2]) -> void:
	var all: Rect2 = floors[0]
	for area: Rect2 in floors:
		all = all.merge(area)
	_grid.region = Rect2i(
		Vector2i((all.position / CELL).floor()), Vector2i((all.size / CELL).ceil())
	)
	_grid.cell_size = Vector2.ONE * CELL
	_grid.offset = Vector2.ONE * CELL * 0.5
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	_grid.fill_solid_region(_grid.region, true)
	for area: Rect2 in floors:
		_grid.fill_solid_region(_cells_in(area), false)
	for i: int in _middles.size():
		_stamp(i)


## Atrás do balcão há chão, mas ninguém de folga chega lá.
func _close_islands(door: Vector3) -> void:
	var edge: Array[Vector2i] = [_open_near(door)]
	var seen: Dictionary[Vector2i, bool] = {edge[0]: true}
	while edge:
		var cell: Vector2i = edge.pop_back()
		for way: Vector2i in SIDES:
			var next: Vector2i = cell + way
			if seen.has(next) or not _grid.is_in_boundsv(next) or _grid.is_point_solid(next):
				continue
			seen[next] = true
			edge.append(next)
	var area: Rect2i = _grid.region
	for x: int in range(area.position.x, area.end.x):
		for y: int in range(area.position.y, area.end.y):
			if not seen.has(Vector2i(x, y)):
				_grid.set_point_solid(Vector2i(x, y))


## Fecha as casas dentro da caixa e encarece as que ficam encostadas nela.
func _stamp(i: int) -> void:
	var far: float = _halves[i].length() + ROOMY
	var near: Rect2i = _cells_in(Rect2(_middles[i] - Vector2.ONE * far, Vector2.ONE * far * 2.0))
	near = near.intersection(_grid.region)
	for x: int in range(near.position.x, near.end.x):
		for y: int in range(near.position.y, near.end.y):
			var cell: Vector2i = Vector2i(x, y)
			if _grid.is_point_solid(cell):
				continue
			var gap: float = _gap(i, _grid.get_point_position(cell))
			if gap < BODY:
				_grid.set_point_solid(cell)
			elif gap < ROOMY:
				_grid.set_point_weight_scale(cell, TIGHT_COST)


func _cells_in(area: Rect2) -> Rect2i:
	var from: Vector2i = Vector2i((area.position / CELL).round())
	return Rect2i(from, Vector2i((area.end / CELL).round()) - from)


func _cell(point: Vector3) -> Vector2i:
	return Vector2i(floori(point.x / CELL), floori(point.z / CELL))


func _point(cell: Vector2i) -> Vector3:
	var at: Vector2 = _grid.get_point_position(cell)
	return Vector3(at.x, 0.0, at.y)


func _has_open_near(point: Vector3) -> bool:
	return _point(_open_near(point)).distance_to(Vector3(point.x, 0.0, point.z)) < CELL * 2.2


func _open_near(point: Vector3) -> Vector2i:
	var here: Vector2i = _cell(point)
	var best: Vector2i = here
	var least: float = INF
	for x: int in range(-NEARBY, NEARBY + 1):
		for y: int in range(-NEARBY, NEARBY + 1):
			var cell: Vector2i = here + Vector2i(x, y)
			if not _grid.is_in_boundsv(cell) or _grid.is_point_solid(cell):
				continue
			var far: float = _point(cell).distance_squared_to(point)
			if far < least:
				least = far
				best = cell
	return best


## A casa mais adiante que se alcança em linha reta sem custar mais que o caminho das casas.
func _farthest(cells: Array[Vector2i], here: int) -> int:
	var best: int = here + 1
	var spent: float = 0.0
	for i: int in range(here + 1, mini(here + AHEAD, cells.size())):
		var step: float = Vector2(cells[i] - cells[i - 1]).length()
		spent += step * _grid.get_point_weight_scale(cells[i])
		if _straight_cost(cells[here], cells[i]) <= spent + 0.01:
			best = i
	return best


func _straight_cost(from: Vector2i, to: Vector2i) -> float:
	var way: Vector2 = Vector2(to - from)
	var count: int = maxi(ceili(way.length() * 2.0), 1)
	var cost: float = 0.0
	for i: int in range(1, count + 1):
		var cell: Vector2i = Vector2i((Vector2(from) + way * i / count).round())
		if _grid.is_point_solid(cell):
			return INF
		cost += _grid.get_point_weight_scale(cell)
	return cost * way.length() / count
