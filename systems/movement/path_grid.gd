class_name PathGrid
extends RefCounted
## Caminhos por um mapa de quadrados de 1 metro. Serve à IA quando a linha reta tem parede.

## Encostado em parede custa mais: o caminho prefere o meio da passagem.
const EDGE_WEIGHT: float = 4.0
## Passar por um perigo no chão só vale se não houver outro caminho.
const DANGER_WEIGHT: float = 40.0

## Corpo com meia largura acima disto não cabe numa fresta de um quadrado.
const WIDE: float = 0.6
## Passos, no máximo, até o primeiro quadrado com folga.
const NEAR_WALK: int = 5
const SIDES: Array[Vector2i] = [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]

## O mapa em uso; nulo em sala aberta, onde basta contornar.
static var current: PathGrid

var _grid: AStarGrid2D = AStarGrid2D.new()
## Só os quadrados com folga em toda a volta.
var _wide: AStarGrid2D = AStarGrid2D.new()


func _init(size: Vector2i) -> void:
	for grid: AStarGrid2D in [_grid, _wide]:
		grid.region = Rect2i(Vector2i.ZERO, size)
		grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
		grid.update()


static func tile_of(spot: Vector3) -> Vector2i:
	return Vector2i(floori(spot.x), floori(spot.z))


static func center_of(tile: Vector2i) -> Vector3:
	return Vector3(tile.x + 0.5, 0.0, tile.y + 0.5)


## Os quadrados a até `reach` metros do ponto.
static func tiles_around(at: Vector3, reach: float) -> Array[Vector2i]:
	var found: Array[Vector2i] = []
	var wide: int = ceili(reach)
	for y: int in range(-wide, wide + 1):
		for x: int in range(-wide, wide + 1):
			var tile: Vector2i = tile_of(at) + Vector2i(x, y)
			if center_of(tile).distance_to(Vector3(at.x, 0.0, at.z)) <= reach:
				found.append(tile)
	return found


## Os quadrados da área, do mais perto ao mais longe do ponto.
static func by_distance(area: Rect2i, wanted: Vector3) -> Array[Vector2i]:
	var all: Array[Vector2i] = []
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			all.append(Vector2i(x, y))
	var from: Callable = func(tile: Vector2i) -> float:
		return center_of(tile).distance_squared_to(Vector3(wanted.x, 0.0, wanted.z))
	all.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			var gap: float = from.call(a) - from.call(b)
			# Empate decidido pela posição: a escolha tem que ser a mesma em toda máquina.
			return gap < 0.0 if absf(gap) > 0.001 else a < b
	)
	return all


func set_solid(tile: Vector2i, solid: bool) -> void:
	_grid.set_point_solid(tile, solid)
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			var near: Vector2i = tile + Vector2i(x, y)
			if _wide.is_in_boundsv(near):
				_wide.set_point_solid(near, not has_room(near))


## Chamado com o mapa pronto: marca as beiradas das paredes.
func weigh_edges() -> void:
	_weigh(_grid.region)


## Um objeto posto com o mapa pronto.
func add_block(tiles: Rect2i) -> void:
	_fill(tiles, true)


func remove_block(tiles: Rect2i) -> void:
	_fill(tiles, false)


func is_blocked(tile: Vector2i) -> bool:
	return not _grid.is_in_boundsv(tile) or _grid.is_point_solid(tile)


## Se há folga em toda a volta deste quadrado.
func has_room(tile: Vector2i) -> bool:
	for y: int in range(-1, 2):
		for x: int in range(-1, 2):
			if is_blocked(tile + Vector2i(x, y)):
				return false
	return true


## Em quantos pedaços o chão da área fica com os quadrados de `shut` fechados. `wide` conta só onde
## um corpo largo cabe.
func parts(area: Rect2i, shut: Array[Vector2i] = [], wide: bool = false) -> int:
	var free: Dictionary[Vector2i, bool] = {}
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var tile: Vector2i = Vector2i(x, y)
			if has_room(tile) if wide else not is_blocked(tile):
				free[tile] = true
	var margin: int = int(wide)
	for tile: Vector2i in shut:
		for y: int in range(-margin, margin + 1):
			for x: int in range(-margin, margin + 1):
				free.erase(tile + Vector2i(x, y))
	var count: int = 0
	while not free.is_empty():
		count += 1
		var edge: Array[Vector2i] = [free.keys()[0]]
		free.erase(edge[0])
		while not edge.is_empty():
			var at: Vector2i = edge.pop_back()
			for side: Vector2i in SIDES:
				if free.erase(at + side):
					edge.append(at + side)
	return count


## Caminho de um corpo largo. Vazio se ele não cabe em passagem nenhuma até lá.
func wide_way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var start: Vector2i = _nearest_free(from, _wide)
	# A folga mais perto pode estar do outro lado da parede: aí não serve.
	var walk: int = _grid.get_id_path(_nearest_free(from, _grid), start).size()
	if walk == 0 or walk > NEAR_WALK:
		return points
	for tile: Vector2i in _wide.get_id_path(start, _nearest_free(to, _wide)):
		if tile != start or start != tile_of(from):
			points.append(center_of(tile))
	return points


## Pontos do caminho, sem o de partida. Vazio se não há como chegar.
## Com `danger_radius`, dá a volta no círculo de perigo.
func way(
	from: Vector3, to: Vector3, danger: Vector3 = Vector3.ZERO, danger_radius: float = 0.0
) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var before: Dictionary[Vector2i, float] = _weigh_danger(danger, danger_radius)
	var ids: Array[Vector2i] = _grid.get_id_path(
		_nearest_free(from, _grid), _nearest_free(to, _grid)
	)
	for tile: Vector2i in before:
		_grid.set_point_weight_scale(tile, before[tile])
	for i: int in range(1, ids.size()):
		points.append(center_of(ids[i]))
	return points


## O primeiro passo de quem sai a pé do círculo de perigo, pelo chão livre e pelo caminho mais
## curto. Infinito se dali não se sai.
func way_out(from: Vector3, danger: Vector3, danger_radius: float) -> Vector3:
	var start: Vector2i = _nearest_free(from, _grid)
	var came: Dictionary[Vector2i, Vector2i] = {start: start}
	var edge: Array[Vector2i] = [start]
	var middle: Vector3 = Vector3(danger.x, 0.0, danger.z)
	while not edge.is_empty():
		var at: Vector2i = edge.pop_front()
		if center_of(at).distance_to(middle) > danger_radius:
			while came[at] != start:
				at = came[at]
			return center_of(at)
		for side: Vector2i in SIDES:
			if not came.has(at + side) and not is_blocked(at + side):
				came[at + side] = at
				edge.append(at + side)
	return Vector3.INF


## O ponto livre mais longe na reta de `anchor` até `wanted`, para ninguém querer ficar
## dentro da parede nem na sala do lado.
func free_spot(anchor: Vector3, wanted: Vector3) -> Vector3:
	var length: float = anchor.distance_to(wanted)
	var steps: int = maxi(ceili(length / 0.5), 1)
	var last: Vector3 = anchor
	for i: int in range(1, steps + 1):
		var spot: Vector3 = anchor.lerp(wanted, float(i) / steps)
		if is_blocked(tile_of(spot)):
			return last
		last = spot
	return wanted


func _fill(tiles: Rect2i, solid: bool) -> void:
	for y: int in range(tiles.position.y, tiles.end.y):
		for x: int in range(tiles.position.x, tiles.end.x):
			set_solid(Vector2i(x, y), solid)
	_weigh(tiles.grow(1).intersection(_grid.region))


func _weigh(area: Rect2i) -> void:
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var tile: Vector2i = Vector2i(x, y)
			if _grid.is_point_solid(tile):
				continue
			var edge: bool = false
			for step: Vector2i in SIDES:
				edge = edge or is_blocked(tile + step)
			_grid.set_point_weight_scale(tile, EDGE_WEIGHT if edge else 1.0)


## Encarece os quadrados do perigo e devolve o peso que eles tinham.
func _weigh_danger(center: Vector3, radius: float) -> Dictionary[Vector2i, float]:
	var before: Dictionary[Vector2i, float] = {}
	if radius <= 0.0:
		return before
	var reach: int = ceili(radius)
	var middle: Vector2i = tile_of(center)
	for y: int in range(-reach, reach + 1):
		for x: int in range(-reach, reach + 1):
			var tile: Vector2i = middle + Vector2i(x, y)
			var away: Vector3 = center_of(tile) - center
			if is_blocked(tile) or Vector2(away.x, away.z).length() > radius:
				continue
			before[tile] = _grid.get_point_weight_scale(tile)
			_grid.set_point_weight_scale(tile, DANGER_WEIGHT)
	return before


func _nearest_free(spot: Vector3, grid: AStarGrid2D) -> Vector2i:
	var tile: Vector2i = tile_of(spot)
	tile = tile.clamp(Vector2i.ZERO, grid.region.size - Vector2i.ONE)
	if not grid.is_point_solid(tile):
		return tile
	var best: Vector2i = tile
	var best_dist: float = INF
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			var next: Vector2i = tile + Vector2i(x, y)
			var dist: float = center_of(next).distance_to(Vector3(spot.x, 0.0, spot.z))
			if not grid.is_in_boundsv(next) or grid.is_point_solid(next):
				continue
			if dist < best_dist:
				best = next
				best_dist = dist
	return best
