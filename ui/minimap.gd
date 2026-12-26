class_name Minimap
extends Control
## Mapa do andar que se preenche conforme a equipe abre salas. As salas só são desenhadas de novo
## quando alguma coisa muda nelas; a bolinha de quem joga é uma peça à parte, que só anda.

const ROOM: float = 19.0
const GAP: float = 4.0
const DOOR: float = 6.0
## Espaço do maior andar possível.
const SPACE: Vector2 = Vector2(FloorPlan.GRID) * (ROOM + GAP)
const KNOWN: Color = Color(0.56, 0.54, 0.6, 0.95)
const GUESS: Color = Color(0.56, 0.54, 0.6, 0.25)
const HERE: Color = Color(1.0, 0.98, 1.0)
const LOCKED: Color = Color(0.85, 0.12, 0.2)
## O desenho do prêmio e a marca do serviço, por cima da sala.
const MARK: float = 5.5
const GOAL: float = 4.5

@export var director_path: NodePath

var _shown: Array = []
var _dot: Control = Control.new()

@onready var _director: BunkerDirector = get_node(director_path)


func _ready() -> void:
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.draw.connect(_draw_dot)
	add_child(_dot)


func _process(_delta: float) -> void:
	_dot.visible = _director.map != null
	if _director.map == null:
		return
	_dot.position = dot_spot()
	var face: Array = _face(_director.map)
	if face != _shown:
		_shown = face
		queue_redraw()


## Onde está quem joga nesta tela, dentro do mapa.
func dot_spot() -> Vector2:
	var at: Vector3 = _director.squad.party.viewed().global_position / FloorMap.CELL
	var spot: Vector2 = Vector2(at.x, at.z) * (ROOM + GAP) - Vector2.ONE * GAP * 0.5
	return spot + _corner(_director.map.plan.rooms.keys())


## Tudo o que aparece no mapa agora, menos a bolinha.
func _face(map: FloorMap) -> Array:
	var face: Array = [map.get_instance_id(), _is_scouted()]
	for link: FloorLink in map.plan.links:
		face.append(link.kind)
	for cell: Vector2i in map.plan.rooms:
		face.append(map.is_open(cell))
		face.append(map.plan.rooms[cell].prize)
	face.append(_director.contract.shown_cell())
	return face


func _is_scouted() -> bool:
	return _director.squad.skill(3, &"recon") > 0.0


func _draw_dot() -> void:
	_dot.draw_circle(Vector2.ZERO, 5.0, MenuStyle.OUTLINE)
	_dot.draw_circle(Vector2.ZERO, 3.4, HERE)


func _draw() -> void:
	var map: FloorMap = _director.map
	if map == null:
		return
	var scouted: bool = _is_scouted()
	for link: FloorLink in map.plan.links:
		_draw_link(map, link, scouted)
	for cell: Vector2i in map.plan.rooms:
		var known: bool = map.is_open(cell)
		if not known and not _is_next_door(map, cell, scouted):
			continue
		var box: Rect2 = _box(cell)
		draw_style_box(
			MenuStyle.chip_box(MenuStyle.OUTLINE, 2, KNOWN if known else GUESS), box.grow(2.0)
		)
		if cell == map.plan.exit:
			_draw_exit(box)
		elif known:
			_draw_prize(box.get_center(), map.plan.rooms[cell].prize)
		if cell == _director.contract.shown_cell():
			_draw_goal(box)


func _draw_link(map: FloorMap, link: FloorLink, scouted: bool) -> void:
	if not map.is_open(link.from) and not map.is_open(link.to):
		return
	# O atalho só aparece para quem já viu o lado fundo dele.
	if link.kind == FloorLink.Kind.SHORTCUT and not map.is_open(link.to) and not scouted:
		return
	var a: Vector2 = _box(link.from).get_center()
	var b: Vector2 = _box(link.to).get_center()
	var color: Color = LOCKED if link.kind == FloorLink.Kind.LOCKED else KNOWN
	draw_line(a, b, MenuStyle.OUTLINE, DOOR + 4.0)
	draw_line(a, b, color, DOOR)


func _draw_exit(box: Rect2) -> void:
	var c: Vector2 = box.get_center()
	var arrow: PackedVector2Array = [c + Vector2(-5, -3), c + Vector2(5, -3), c + Vector2(0, 5)]
	draw_colored_polygon(arrow, MenuStyle.OUTLINE)


## O que a sala já vista ainda não pagou.
func _draw_prize(at: Vector2, prize: FloorRoom.Prize) -> void:
	var color: Color = DoorSign.color_of(prize as int as DoorSign.Kind)
	match prize:
		FloorRoom.Prize.MONEY:
			_disc(at, "$")
		FloorRoom.Prize.HEAL:
			HudDraw.cross(self, at, MARK + 2.0, MenuStyle.OUTLINE)
			HudDraw.cross(self, at, MARK, color)
		FloorRoom.Prize.GAS:
			var pill: Rect2 = Rect2(at - Vector2(2.5, MARK), Vector2(5.0, MARK * 2.0))
			draw_rect(pill.grow(2.0), MenuStyle.OUTLINE)
			draw_rect(pill, color)


func _disc(at: Vector2, letter: String) -> void:
	draw_circle(at, MARK + 1.5, MenuStyle.OUTLINE)
	var corner: Vector2 = at + Vector2(-MARK, 4.5)
	var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
	draw_string(MenuStyle.HEAVY, corner, letter, middle, MARK * 2.0, 12, Coin.COLOR)


## Losango lilás no canto da sala em que está o serviço do contrato.
func _draw_goal(box: Rect2) -> void:
	var at: Vector2 = box.position + Vector2(box.size.x, 0.0)
	for reach: float in [GOAL + 2.0, GOAL]:
		var gem: PackedVector2Array = [
			at + Vector2(0, -reach),
			at + Vector2(reach, 0),
			at + Vector2(0, reach),
			at + Vector2(-reach, 0)
		]
		draw_colored_polygon(gem, MenuStyle.LILAC if reach == GOAL else MenuStyle.OUTLINE)


func _is_next_door(map: FloorMap, cell: Vector2i, scouted: bool) -> bool:
	for next: Vector2i in map.plan.neighbors(cell):
		if not map.is_open(next):
			continue
		var link: FloorLink = map.plan.link_between(cell, next)
		if link.kind != FloorLink.Kind.SHORTCUT or scouted or next == link.to:
			return true
	return false


func _box(cell: Vector2i) -> Rect2:
	return box_of(cell, _director.map.plan.rooms.keys())


## O quadrado de uma sala, com o andar inteiro encostado no canto direito do alto.
static func box_of(cell: Vector2i, cells: Array) -> Rect2:
	return Rect2(Vector2(cell) * (ROOM + GAP) + _corner(cells), Vector2.ONE * ROOM)


static func _corner(cells: Array) -> Vector2:
	var right: int = 0
	var top: int = FloorPlan.GRID.y
	for cell: Vector2i in cells:
		right = maxi(right, cell.x)
		top = mini(top, cell.y)
	return Vector2(FloorPlan.GRID.x - 1 - right, -top) * (ROOM + GAP)
