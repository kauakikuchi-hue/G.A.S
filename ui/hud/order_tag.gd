class_name OrderTag
extends HudCard
## A ordem em vigor, escrita, e a formação, desenhada. O desenho apaga quando ela se desfaz.

const FOLLOW: String = "SEGUIR"
const SIZE: int = 14
## Espaço do desenho da formação, com o líder em branco e a frente para a direita.
const PICTURE: Vector2 = Vector2(46.0, 23.0)
const ALLY: float = 2.0
const LEAD: float = 2.7
## Metros que o desenho mostra: para a frente, para trás e para cada lado.
const AHEAD: float = 1.8
const BEHIND: float = 5.2
const ASIDE: float = 4.2
## Abaixo de 1, afasta do líder quem está perto: a tela é pequena para a distância real.
const SPREAD: float = 0.5
## Segundos entre duas olhadas em quem está no lugar.
const LOOK_EVERY: float = 0.1

var _holds: bool = false
var _wait: float = 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0 and squad.player:
		_wait = LOOK_EVERY
		_holds = squad.formation_holds()
	super(delta)


func order_text() -> String:
	var title: String = squad.orders.title()
	return title if title else FOLLOW


## Onde fica cada ponto dentro do desenho; o primeiro é o líder.
static func dots(formation: FormationData) -> PackedVector2Array:
	var room: Vector2 = PICTURE - Vector2.ONE * LEAD * 2.0
	var lead: Vector2 = Vector2(BEHIND / (AHEAD + BEHIND) * room.x, room.y * 0.5)
	var spots: PackedVector2Array = [lead + Vector2.ONE * LEAD]
	for slot: Vector3 in formation.slots:
		var side: float = signf(slot.x) * pow(absf(slot.x) / ASIDE, SPREAD)
		var ahead: float = -slot.z / (AHEAD + BEHIND) * room.x
		spots.append(spots[0] + Vector2(ahead, side * room.y * 0.5))
	return spots


func _face() -> Array:
	return [order_text(), squad.formation(), _holds] if squad.player else []


func _draw() -> void:
	if squad.player == null:
		return
	var ink: Color = MenuStyle.INK
	var paper: Color = Color(MenuStyle.PAPER, 0.88)
	draw_style_box(MenuStyle.chip_box(MenuStyle.OUTLINE, 2, paper), Rect2(Vector2.ZERO, size))
	_draw_sign(Vector2(15.0, size.y * 0.5), ink)
	HudDraw.text(self, Vector2(27.0, size.y * 0.5 + 5.0), order_text(), SIZE, ink)
	var from: Vector2 = Vector2(size.x - PICTURE.x - 6.0, (size.y - PICTURE.y) * 0.5)
	draw_rect(Rect2(from - Vector2(5.0, -3.0), Vector2(1.5, PICTURE.y - 6.0)), Color(ink, 0.25))
	var lit: float = 1.0 if _holds else 0.35
	var spots: PackedVector2Array = dots(squad.formation())
	for i: int in range(1, spots.size()):
		draw_circle(from + spots[i], ALLY, Color(ink, 0.8 * lit), true, -1.0, true)
	draw_circle(from + spots[0], LEAD, Color(1.0, 1.0, 1.0, lit), true, -1.0, true)


## Seta para quem anda, alvo para focar, escudo para defender.
func _draw_sign(c: Vector2, ink: Color) -> void:
	match squad.orders.kind:
		SquadOrders.Kind.FOCUS:
			draw_arc(c, 5.0, 0.0, TAU, 24, ink, 1.8, true)
			draw_circle(c, 1.8, ink, true, -1.0, true)
		SquadOrders.Kind.DEFEND:
			var shield: PackedVector2Array = [
				c + Vector2(-5, -6),
				c + Vector2(5, -6),
				c + Vector2(5, 1),
				c + Vector2(0, 6.5),
				c + Vector2(-5, 1),
			]
			draw_colored_polygon(shield, ink)
		_:
			var way: float = -1.0 if squad.orders.kind == SquadOrders.Kind.RETREAT else 1.0
			var arrow: PackedVector2Array = [
				c + Vector2(-5 * way, -5.5),
				c + Vector2(5.5 * way, 0),
				c + Vector2(-5 * way, 5.5),
				c + Vector2(-2 * way, 0),
			]
			draw_colored_polygon(arrow, ink)
