class_name Minimap
extends Control
## Mapa do andar que se preenche conforme a equipe abre salas.

const ROOM: float = 26.0
const GAP: float = 5.0
const DOOR: float = 8.0
const KNOWN: Color = Color(0.55, 0.6, 0.64, 0.85)
const GUESS: Color = Color(0.4, 0.43, 0.47, 0.35)
const HERE: Color = Color(1.0, 0.86, 0.35)
const LOCKED: Color = Color(0.9, 0.3, 0.25)

@export var director_path: NodePath

@onready var _director: BunkerDirector = get_node(director_path)


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var map: FloorMap = _director.map
	if map == null:
		return
	var scouted: bool = _director.squad.skill(3, &"recon") > 0.0
	for link: FloorLink in map.plan.links:
		_draw_link(map, link, scouted)
	for cell: Vector2i in map.plan.rooms:
		var known: bool = map.is_open(cell)
		if not known and not _is_next_door(map, cell, scouted):
			continue
		var box: Rect2 = _box(cell)
		draw_rect(box.grow(2.0), GasPanel.OUTLINE)
		draw_rect(box, KNOWN if known else GUESS)
		if cell == map.plan.exit:
			_draw_exit(box)
	var at: Vector3 = _director.squad.party.viewed().global_position / FloorMap.CELL
	var dot: Vector2 = Vector2(at.x, at.z) * (ROOM + GAP) - Vector2.ONE * GAP * 0.5
	draw_circle(dot, 6.0, GasPanel.OUTLINE)
	draw_circle(dot, 4.0, HERE)


func _draw_link(map: FloorMap, link: FloorLink, scouted: bool) -> void:
	if not map.is_open(link.from) and not map.is_open(link.to):
		return
	# O atalho só aparece para quem já viu o lado fundo dele.
	if link.kind == FloorLink.Kind.SHORTCUT and not map.is_open(link.to) and not scouted:
		return
	var a: Vector2 = _box(link.from).get_center()
	var b: Vector2 = _box(link.to).get_center()
	var color: Color = LOCKED if link.kind == FloorLink.Kind.LOCKED else KNOWN
	draw_line(a, b, GasPanel.OUTLINE, DOOR + 4.0)
	draw_line(a, b, color, DOOR)


func _draw_exit(box: Rect2) -> void:
	var c: Vector2 = box.get_center()
	var arrow: PackedVector2Array = [c + Vector2(-7, -4), c + Vector2(7, -4), c + Vector2(0, 7)]
	draw_colored_polygon(arrow, GasPanel.INK)


func _is_next_door(map: FloorMap, cell: Vector2i, scouted: bool) -> bool:
	for next: Vector2i in map.plan.neighbors(cell):
		if not map.is_open(next):
			continue
		var link: FloorLink = map.plan.link_between(cell, next)
		if link.kind != FloorLink.Kind.SHORTCUT or scouted or next == link.to:
			return true
	return false


func _box(cell: Vector2i) -> Rect2:
	return Rect2(Vector2(cell) * (ROOM + GAP), Vector2.ONE * ROOM)
