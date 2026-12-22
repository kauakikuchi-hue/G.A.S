class_name PathGrid
extends RefCounted
## Caminhos por um mapa de quadrados de 1 metro. Serve à IA quando a linha reta tem parede.

## Encostado em parede custa mais: o caminho prefere o meio da passagem.
const EDGE_WEIGHT: float = 4.0

## O mapa em uso; nulo em sala aberta, onde basta contornar.
static var current: PathGrid

var _grid: AStarGrid2D = AStarGrid2D.new()


func _init(size: Vector2i) -> void:
	_grid.region = Rect2i(Vector2i.ZERO, size)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()


static func tile_of(spot: Vector3) -> Vector2i:
	return Vector2i(floori(spot.x), floori(spot.z))


static func center_of(tile: Vector2i) -> Vector3:
	return Vector3(tile.x + 0.5, 0.0, tile.y + 0.5)


func set_solid(tile: Vector2i, solid: bool) -> void:
	_grid.set_point_solid(tile, solid)


## Chamado com o mapa pronto: marca as beiradas das paredes.
func weigh_edges() -> void:
	var size: Vector2i = _grid.region.size
	for y: int in size.y:
		for x: int in size.x:
			var tile: Vector2i = Vector2i(x, y)
			if _grid.is_point_solid(tile):
				continue
			for step: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if is_blocked(tile + step):
					_grid.set_point_weight_scale(tile, EDGE_WEIGHT)


func is_blocked(tile: Vector2i) -> bool:
	return not _grid.is_in_boundsv(tile) or _grid.is_point_solid(tile)


## Pontos do caminho, sem o de partida. Vazio se não há como chegar.
func way(from: Vector3, to: Vector3) -> PackedVector3Array:
	var points: PackedVector3Array = PackedVector3Array()
	var ids: Array[Vector2i] = _grid.get_id_path(_nearest_free(from), _nearest_free(to))
	for i: int in range(1, ids.size()):
		points.append(center_of(ids[i]))
	return points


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


func _nearest_free(spot: Vector3) -> Vector2i:
	var tile: Vector2i = tile_of(spot)
	tile = tile.clamp(Vector2i.ZERO, _grid.region.size - Vector2i.ONE)
	if not _grid.is_point_solid(tile):
		return tile
	var best: Vector2i = tile
	var best_dist: float = INF
	for y: int in range(-2, 3):
		for x: int in range(-2, 3):
			var next: Vector2i = tile + Vector2i(x, y)
			var dist: float = center_of(next).distance_to(Vector3(spot.x, 0.0, spot.z))
			if not is_blocked(next) and dist < best_dist:
				best = next
				best_dist = dist
	return best
