class_name WaterRipples
extends Node
## Quem mexe na água do andar: passos, corridas, quedas, golpes e explosões. As ondas em si são
## contadas em `WaterGrid`.

## Pontos da grade por metro. O quadrado simulado tem 32 metros e acompanha a câmera.
const FINE: float = WaterGrid.SIDE / 32.0
## Pontos por metro do desenho das paredes.
const SOLID_FINE: int = 4
## Chão entre dois passos.
const STRIDE: float = 0.8
const STEP_RADIUS: float = 0.2
const STEP_PUSH: float = 1.1
const FOOT_APART: float = 0.13
## Monstro mexe menos: a água não pode esconder o aviso do golpe dele.
const ENEMY_SHARE: float = 0.55
## Correndo ou esquivando, o corpo também arrasta água.
const DRAG_FROM: float = 1.5
const DRAG_PUSH: float = 0.07
## O corpo bate no chão este tanto depois de tombar.
const FALL_WAIT: int = 15
const FALL_RADIUS: float = 0.5
const FALL_PUSH: float = 2.0
## Acima disto ele foi posto em outro lugar, e não andou.
const JUMP: float = 1.2
const MOST_DROPS: int = 64

## Quem anda na água sem ter vida para perder.
const WADERS: StringName = &"waders"

static var current: WaterRipples

## Pancadas à espera do próximo passo: meio em x e z, raio e força, em metros.
var drops: PackedVector4Array = PackedVector4Array()

var _grid: WaterGrid
var _pools: Array[MeshInstance3D] = []
## Sem tipo na chave: com tipo, o Godot não deixa apagar um corpo que já saiu de cena.
var _walkers: Dictionary = {}


## Um corpo dentro da água.
class Walker:
	extends RefCounted
	var spot: Vector3
	var walked: float = 0.0
	var foot: float = 1.0
	var up: bool = true
	var fall_left: int = -1
	var share: float = 1.0


## Mexe na água neste ponto, se houver água. `radius` em metros.
static func splash(at: Vector3, radius: float, push: float) -> void:
	if current:
		current.drops.append(Vector4(at.x, at.z, radius, push))


## O desenho das paredes do andar. Caixa e máquina entram um pouco menores que o quadrado delas.
static func solid_of(map: FloorMap) -> Image:
	var size: Vector2i = FloorPlan.GRID * FloorMap.CELL
	var image: Image = Image.create_empty(
		size.x * SOLID_FINE, size.y * SOLID_FINE, false, Image.FORMAT_L8
	)
	image.fill(Color.WHITE)
	for room: FloorRoom in map.plan.rooms.values():
		for y: int in FloorMap.CELL:
			for x: int in FloorMap.CELL:
				var letter: String = FloorMap.letter_at(map.plan, room, x, y)
				if letter == "#":
					continue
				var spot: Vector2i = (room.cell * FloorMap.CELL + Vector2i(x, y)) * SOLID_FINE
				image.fill_rect(Rect2i(spot, Vector2i.ONE * SOLID_FINE), Color.BLACK)
				if RoomLayouts.is_solid(letter):
					var inner: Rect2i = Rect2i(spot, Vector2i.ONE * SOLID_FINE).grow(-1)
					image.fill_rect(inner, Color.WHITE)
	return image


func setup(map: FloorMap, pools: Array[MeshInstance3D]) -> WaterRipples:
	name = "Ripples"
	_pools = pools
	if WaterGrid.works():
		_grid = WaterGrid.new(solid_of(map), Vector2(FloorPlan.GRID * FloorMap.CELL) * FINE)
	return self


func _enter_tree() -> void:
	current = self


func _exit_tree() -> void:
	if current == self:
		current = null
	if _grid:
		_show(null, Vector2.ZERO)
		_grid.clear()
		_grid = null


func _physics_process(_delta: float) -> void:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var life: Damageable = node as Damageable
		if life and life.body():
			_follow(life.body(), life.is_alive(), 1.0 + life.extra_radius)
	for node: Node in get_tree().get_nodes_in_group(WADERS):
		_follow(node as Node3D, true, 1.3)
	for body: Variant in _walkers.keys():
		if not is_instance_valid(body):
			_walkers.erase(body)
	if drops.size() > MOST_DROPS:
		drops = drops.slice(drops.size() - MOST_DROPS)
	if _grid:
		var focus: Vector2 = _middle()
		var fine: PackedVector4Array = PackedVector4Array()
		for drop: Vector4 in drops:
			if maxf(absf(drop.x - focus.x), absf(drop.y - focus.y)) < 15.0:
				fine.append(Vector4(drop.x * FINE, drop.y * FINE, drop.z * FINE, drop.w))
		_grid.advance(fine, focus * FINE)
		_show(_grid.picture, focus)
	drops.clear()


## Um quadro deste corpo: cada passo é uma pancada do lado do pé, e correr arrasta a água.
func _follow(body: Node3D, up: bool, size: float) -> void:
	if not body.is_visible_in_tree():
		_walkers.erase(body)
		return
	var spot: Vector3 = body.global_position
	var one: Walker = _walkers.get(body)
	if one == null:
		one = Walker.new()
		one.spot = spot
		one.up = up
		one.share = ENEMY_SHARE if body is EnemyCube else 1.0
		_walkers[body] = one
	var moved: Vector3 = spot - one.spot
	moved.y = 0.0
	one.spot = spot
	if one.up and not up:
		one.fall_left = FALL_WAIT
	one.up = up
	if one.fall_left >= 0:
		one.fall_left -= 1
		if one.fall_left == 0:
			splash(spot, FALL_RADIUS * size, FALL_PUSH)
	var far: float = moved.length()
	if not up or far > JUMP or far < 0.001:
		return
	one.walked += far
	var pace: float = far * Engine.physics_ticks_per_second
	if pace > DRAG_FROM:
		splash(spot, STEP_RADIUS * size, one.share * DRAG_PUSH * minf(pace / 5.0, 2.0))
	if one.walked >= STRIDE * size:
		one.walked -= STRIDE * size
		one.foot = -one.foot
		var aside: Vector3 = moved.cross(Vector3.UP).normalized() * FOOT_APART * one.foot
		splash(spot + aside * size, STEP_RADIUS * size, STEP_PUSH * one.share)


## O ponto do chão que a câmera olha.
func _middle() -> Vector2:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return Vector2.ZERO
	var ahead: Vector3 = -camera.global_basis.z
	var spot: Vector3 = camera.global_position
	if ahead.y < -0.1:
		spot += ahead * (-spot.y / ahead.y)
	return Vector2(spot.x, spot.z)


func _show(picture: Texture2DRD, focus: Vector2) -> void:
	for pool: MeshInstance3D in _pools:
		if picture == null or pool.is_visible_in_tree():
			var mat: ShaderMaterial = pool.material_override
			mat.set_shader_parameter("ripples", picture)
			mat.set_shader_parameter("ripple_focus", focus)
