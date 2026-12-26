class_name KitTable
extends Control
## A bancada de inspeção: o que o agente tem está em cima da mesa; o que não tem é só o contorno em
## fita. As medidas são as do desenho aprovado (docs/mecanicas/inventario.png, 1920 por 1080);
## `PART` as leva para a tela do jogo, que tem 1152 por 648.

enum Look { PLAIN, FAINT, TAPE, GLOW, SPENT }

const PART: float = 0.6
const PAGE: Vector2 = Vector2(1920.0, 1080.0)
const PIECE: Shader = preload("res://ui/inventory/piece.gdshader")
const GROUND: Shader = preload("res://ui/inventory/ground.gdshader")
const WALL: Texture2D = preload("res://ui/paper/parede.jpg")
const BENCH: Texture2D = preload("res://ui/paper/bancada.jpg")

const PANEL: Rect2 = Rect2(48.0, 32.0, 1824.0, 984.0)
const PHOTO: Rect2 = Rect2(80.0, 154.0, 430.0, 606.0)
const TABLE: Rect2 = Rect2(534.0, 154.0, 640.0, 606.0)
const GUN: Rect2 = Rect2(552.0, 168.0, 456.0, 184.0)
const STRIP: Rect2 = Rect2(534.0, 784.0, 1284.0, 134.0)
const LEFT: float = 1206.0
const RIGHT: float = 1818.0
const TABS: Vector2 = Vector2(128.0, 66.0)
const TAB: Vector2 = Vector2(104.0, 64.0)
const TAB_STEP: float = 116.0
const CAP: float = 36.0
const CLOSE: Rect2 = Rect2(526.0, 930.0, 190.0, 56.0)
const FOOT: float = 940.0
const REACTIONS: Rect2 = Rect2(1206.0, 716.0, 612.0, 44.0)
const EMPTY_REACTION: float = 40.0

const PALE: Color = Color(0.788, 0.769, 0.812)
const EMPTY: Color = Color(0.2, 0.188, 0.227)
const TAKEN_INK: Color = Color(0.706, 0.529, 0.902)
const DOWN_FILL: Color = Color(0.251, 0.031, 0.063)
const DOWN_INK: Color = Color(1.0, 0.4, 0.459)
const CHOSEN: Color = Color(0.2, 0.129, 0.247)
const RULER: Color = Color(0.106, 0.094, 0.122, 0.69)
const STRIP_FILL: Color = Color(0.043, 0.039, 0.051, 0.6)
const LOW_AMMO: float = 0.3
## Quanto uma linha de texto pode ocupar, da faixa de baixo.
const EFFECT_LEFT: float = 560.0
const GAIN_ROOM: float = 440.0

var squad: Squad
var agent: AgentCube
## Quem aparece no alto, na ordem dos números.
var members: Array[AgentCube] = []
var place: String = ""
## O lugar escolhido; ele continua o mesmo quando se olha outro agente.
var chosen: StringName = &"path1"

var _items: Dictionary[StringName, SheetItem] = {}
var _boxes: Dictionary[StringName, Rect2] = {}
var _pictures: Dictionary[StringName, TextureRect] = {}
var _face: Array = []
var _number: int = 0
var _role: Label = MenuStyle.painted("", 30)
var _body_photo: TextureRect
var _body_shot: FigureStage = FigureStage.new().setup(false)
var _gun_shot: FigureStage = FigureStage.new().setup(true)


func _init() -> void:
	size = PAGE * PART
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	add_child(_body_shot)
	add_child(_gun_shot)
	_lay_rubber()
	_lay_ground(WALL, PHOTO, Rect2(320.9, 100.1, 489.2, 689.5), [1.288, -0.075, 170.0, 0.5])
	_lay_ground(BENCH, TABLE, Rect2(177.6, 67.4, 668.7, 633.2), [1.35, 0.0, 60.0, 0.6])
	_body_photo = _put_photo(
		&"body", _body_shot, PHOTO, [Vector2(-0.042, 0.0165), 0.016, 0.6, 1.15]
	)
	_put_photo(&"gun", _gun_shot, GUN, [Vector2(-0.018, 0.065), 0.02, 0.69, 1.12])
	add_child(_role)


func _process(_delta: float) -> void:
	if is_instance_valid(agent) and _seen() != _face:
		refresh()


## Mostra este agente.
func show_agent(new_agent: AgentCube) -> void:
	agent = new_agent
	refresh()


## Lê tudo de novo. A foto só é refeita quando o corpo muda.
func refresh() -> void:
	_face = _seen()
	if agent.number() != _number:
		_number = agent.number()
		_body_shot.show_agent(agent)
		_gun_shot.show_agent(agent)
		_role.text = AgentSheet.role(agent).display_name.to_upper()
	# Nome comprido encolhe até caber embaixo da foto.
	_role.scale = Vector2.ONE * minf(1.0, 326.0 * PART / _role.get_minimum_size().x)
	_role.position = _at(184.0, 824.0) - Vector2(0.0, _role.get_theme_font(&"font").get_ascent(30))
	_items.clear()
	_boxes.clear()
	_read_items()
	if not _items.has(chosen):
		chosen = &"power"
	_lay_pictures()
	# Quem está no chão perde a luz da foto.
	var paint: ShaderMaterial = _body_photo.material as ShaderMaterial
	paint.set_shader_parameter(&"gray", 1.0 if agent.is_down() else 0.0)
	paint.set_shader_parameter(&"light", 0.55 if agent.is_down() else 1.15)
	queue_redraw()


func spots() -> Array[StringName]:
	return _items.keys()


func item(spot: StringName) -> SheetItem:
	return _items.get(spot)


## A caixa deste lugar, em pontos da tela do jogo.
func box(spot: StringName) -> Rect2:
	return _scaled(_boxes[spot])


## Escolhe este lugar. Falso se ele já era o escolhido, ou não existe.
func choose(spot: StringName) -> bool:
	if spot == chosen or not _items.has(spot):
		return false
	chosen = spot
	queue_redraw()
	return true


## Um passo das setas.
func walk(turn: Vector2i) -> bool:
	return choose(next_spot(_boxes, chosen, turn))


## O lugar mais perto daquele lado: conta mais quem está na mesma linha.
static func next_spot(
	boxes: Dictionary[StringName, Rect2], from: StringName, turn: Vector2i
) -> StringName:
	var here: Rect2 = boxes[from]
	var best: StringName = from
	var least: float = INF
	for spot: StringName in boxes:
		var there: Rect2 = boxes[spot]
		var ahead: float = 0.0
		var aside: float = 0.0
		if turn.x != 0:
			ahead = there.position.x - here.end.x if turn.x > 0 else here.position.x - there.end.x
			aside = maxf(here.position.y - there.end.y, there.position.y - here.end.y)
		else:
			ahead = there.position.y - here.end.y if turn.y > 0 else here.position.y - there.end.y
			aside = maxf(here.position.x - there.end.x, there.position.x - here.end.x)
		if spot == from or ahead < -8.0:
			continue
		var middle: Vector2 = (there.get_center() - here.get_center()).abs()
		var off: float = middle.y if turn.x != 0 else middle.x
		var cost: float = maxf(ahead, 0.0) + maxf(aside, 0.0) * 4.0 + off * 0.2
		if cost < least:
			least = cost
			best = spot
	return best


## O lugar embaixo deste ponto, ou vazio.
func spot_at(point: Vector2) -> StringName:
	for spot: StringName in _boxes:
		if box(spot).has_point(point):
			return spot
	return &""


## O número do alto embaixo deste ponto, ou nulo.
func member_at(point: Vector2) -> AgentCube:
	for i: int in members.size():
		if tab_box(i).has_point(point):
			return members[i]
	return null


func tab_box(index: int) -> Rect2:
	return _scaled(_tab(index))


func close_box() -> Rect2:
	return _scaled(CLOSE)


## O tamanho das fotos em pontos de verdade desta tela.
func fit(stretch: float) -> void:
	_body_shot.fit(PHOTO.size * PART * stretch)
	_gun_shot.fit(GUN.size * PART * stretch)


## Tudo o que pode mudar com a tela aberta. No online o jogo segue atrás.
func _seen() -> Array:
	var state: GasState = agent.gas.state
	var mag: WeaponMagazine = agent.shot.magazine
	var raw: Variant = state.get(&"reactions")
	var clocks: Array[int] = []
	for member: AgentCube in members:
		clocks.append(_seconds_of(member) if is_instance_valid(member) else -1)
	return [
		agent.tag,
		AgentSheet.life_now(agent),
		AgentSheet.max_life(agent),
		state.uses_left,
		state.revealed,
		state.disease,
		state.cost_scale,
		(raw as Array).size() if raw is Array else 0,
		mag.rounds,
		mag.reserve,
		agent.wallet.money,
		agent.skills.boosts.size(),
		agent.is_down(),
		squad.formation() if squad else null,
		clocks,
		KeyBinds.on_pad,
		KeyBinds.on_touch,
		place,
	]


func _seconds_of(member: AgentCube) -> int:
	return HudDraw.seconds(squad, member) if squad else -1


func _read_items() -> void:
	_put(&"life", AgentSheet.life(agent), PHOTO)
	_put(&"weapon", AgentSheet.weapon(agent), Rect2(552.0, 168.0, 604.0, 224.0))
	_put(&"gear", AgentSheet.gear(agent), Rect2(552.0, 414.0, 296.0, 152.0))
	_put(&"finisher", AgentSheet.finisher(agent), Rect2(858.0, 414.0, 298.0, 152.0))
	var kit: Array[SheetItem] = AgentSheet.kit(agent)
	for i: int in kit.size():
		_put(StringName("kit%d" % i), kit[i], Rect2(550.0 + i * 122.0, 586.0, 120.0, 168.0))
	var paths: Array[SheetItem] = AgentSheet.paths(agent)
	for i: int in paths.size():
		_put(StringName("path%d" % i), paths[i], Rect2(LEFT + i * 208.0, 154.0, 196.0, 212.0))
	var basics: Array[SheetItem] = AgentSheet.basics(agent)
	for i: int in basics.size():
		_put(StringName("basic%d" % i), basics[i], Rect2(1198.0, 387.0 + i * 47.0, 628.0, 44.0))
	_put(&"gas", AgentSheet.gas(agent), Rect2(1214.0, 590.0, 254.0, 120.0))
	_put(&"power", AgentSheet.power(agent), Rect2(1488.0, 598.0, 330.0, 58.0))
	var sick: SheetItem = AgentSheet.disease(agent)
	var body: SheetItem = AgentSheet.body(agent)
	var left: float = 1500.0
	if sick:
		var wide: float = _wide(sick.title.to_upper(), 27.0) + 24.0
		_put(&"disease", sick, Rect2(left, 668.0, wide, 40.0))
		left += wide + 16.0
	var room: float = minf(_wide(body.title, 27.0), RIGHT - left)
	_put(&"bodytype", body, Rect2(left - 6.0, 668.0, room + 12.0, 40.0))
	_put_reactions(AgentSheet.reactions(agent))
	_put_keys()


func _put(spot: StringName, what: SheetItem, where: Rect2) -> void:
	_items[spot] = what
	_boxes[spot] = where


## Cada reação ocupa o que o nome pede; se as cinco não cabem, todas encolhem juntas.
func _put_reactions(list: Array[SheetItem]) -> void:
	var gap: float = 8.0
	var bare: int = AgentSheet.MAX_REACTIONS - list.size()
	var room: float = REACTIONS.size.x - bare * EMPTY_REACTION
	room -= (AgentSheet.MAX_REACTIONS - 1) * gap
	var wides: Array[float] = []
	var total: float = 0.0
	for one: SheetItem in list:
		wides.append(_wide(one.title, 24.0) + 28.0)
		total += wides[-1]
	var squeeze: float = minf(1.0, room / maxf(total, 1.0))
	var x: float = REACTIONS.position.x
	for i: int in list.size():
		var where: Rect2 = Rect2(x, REACTIONS.position.y, wides[i] * squeeze, REACTIONS.size.y)
		_put(StringName("reaction%d" % i), list[i], where)
		x += wides[i] * squeeze + gap


## A esquiva e o que só este número faz, com as teclas deles, na linha de baixo.
func _put_keys() -> void:
	var x: float = RIGHT
	var ability: SheetItem = AgentSheet.ability(agent, squad)
	for one: Array in [[&"ability", ability], [&"dodge", AgentSheet.dodge(agent)]]:
		var what: SheetItem = one[1]
		var wide: float = _wide(what.title, 28.0) + _cap_room(what.action) + 24.0
		x -= wide
		_put(one[0], what, Rect2(x, FOOT - 6.0, wide, 48.0))
		x -= 12.0


func _cap_text(action: StringName) -> String:
	if action.is_empty() or KeyBinds.on_touch:
		return ""
	return KeyBinds.short(action)


## Quanto a tecla ocupa antes do texto; zero se não há tecla para mostrar.
func _cap_room(action: StringName) -> float:
	var text: String = _cap_text(action)
	return KeyCap.width(text, CAP * PART, 12) / PART + 12.0 if text else 0.0


# ---- as peças que não são desenhadas à mão ----


func _lay_rubber() -> void:
	var panel: Panel = Panel.new()
	var flat: StyleBoxFlat = StyleBoxFlat.new()
	panel.add_theme_stylebox_override(&"panel", flat)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.show_behind_parent = true
	# No tamanho do desenho e encolhido inteiro: a costura encolhe junto.
	panel.size = PANEL.size
	panel.position = PANEL.position * PART
	panel.scale = Vector2.ONE * PART
	add_child(panel)
	MenuStyle.sew(panel, 20.0)


func _lay_ground(art: Texture2D, where: Rect2, cut: Rect2, tone: Array) -> void:
	var piece: AtlasTexture = AtlasTexture.new()
	piece.atlas = art
	piece.region = cut
	var rect: TextureRect = _frame(piece, where)
	rect.show_behind_parent = true
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = GROUND
	mat.set_shader_parameter(&"size", where.size * PART)
	mat.set_shader_parameter(&"light", tone[0])
	mat.set_shader_parameter(&"lift", tone[1])
	mat.set_shader_parameter(&"edge", float(tone[2]) * PART)
	mat.set_shader_parameter(&"dark", tone[3])
	rect.material = mat


func _put_photo(id: StringName, stage: FigureStage, where: Rect2, look: Array) -> TextureRect:
	var rect: TextureRect = _frame(stage.get_texture(), where)
	var mat: ShaderMaterial = ShaderMaterial.new()
	mat.shader = PIECE
	mat.set_shader_parameter(&"photo", 1.0)
	mat.set_shader_parameter(&"shade_at", look[0])
	mat.set_shader_parameter(&"shade_soft", look[1])
	mat.set_shader_parameter(&"shade", Color(0.0, 0.0, 0.0, look[2]))
	mat.set_shader_parameter(&"light", look[3])
	rect.material = mat
	rect.name = id.capitalize()
	rect.flip_h = stage == _gun_shot
	return rect


func _frame(art: Texture2D, where: Rect2) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.texture = art
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = where.position * PART
	rect.size = where.size * PART
	add_child(rect)
	return rect


func _lay_pictures() -> void:
	_picture(&"gear", _items[&"gear"], Rect2(566.0, 420.0, 136.0, 136.0))
	_picture(&"finisher", _items[&"finisher"], Rect2(858.0, 414.0, 146.0, 146.0))
	for i: int in AgentSheet.KIT.size():
		var kit: StringName = StringName("kit%d" % i)
		_picture(kit, _items[kit], Rect2(560.0 + i * 122.0, 590.0, 100.0, 100.0))
	for i: int in 3:
		var path: StringName = StringName("path%d" % i)
		var look: Look = Look.PLAIN if _items[path].has else Look.FAINT
		_picture(path, _items[path], Rect2(LEFT + 35.0 + i * 208.0, 168.0, 130.0, 130.0), look)
	for i: int in 4:
		var basic: StringName = StringName("basic%d" % i)
		var look: Look = Look.PLAIN if _items[basic].has else Look.FAINT
		_picture(basic, _items[basic], Rect2(1210.0, 387.0 + i * 47.0, 44.0, 44.0), look)
	var state: GasState = agent.gas.state
	var capsule: SheetItem = SheetItem.new().pictured(&"gas_capsule")
	for i: int in state.settings.uses_per_mission:
		var look: Look = Look.GLOW if i < state.uses_left else Look.SPENT
		var where: Rect2 = Rect2(1202.0 + i * 80.0, 592.0, 118.0, 118.0)
		_picture(StringName("capsule%d" % i), capsule, where, look)


func _picture(id: StringName, what: SheetItem, where: Rect2, look: Look = Look.PLAIN) -> void:
	if not _pictures.has(id):
		_pictures[id] = _frame(null, where)
		var fresh: ShaderMaterial = ShaderMaterial.new()
		fresh.shader = PIECE
		_pictures[id].material = fresh
	_pictures[id].texture = ShopCard.picture(what.image)
	if look == Look.PLAIN and not what.has:
		look = Look.TAPE
	var mat: ShaderMaterial = _pictures[id].material as ShaderMaterial
	var glows: bool = look == Look.GLOW
	var shade: Color = Color(GasFx.COLOR, 1.0) if glows else Color(0.0, 0.0, 0.0, 0.6)
	mat.set_shader_parameter(&"shade", Color.TRANSPARENT if look == Look.SPENT else shade)
	mat.set_shader_parameter(&"shade_at", Vector2.ZERO if glows else Vector2(0.05, 0.075))
	mat.set_shader_parameter(&"shade_soft", 0.09 if glows else 0.035)
	mat.set_shader_parameter(&"tape", 0.025 if look == Look.TAPE else 0.0)
	mat.set_shader_parameter(&"gray", 1.0 if look in [Look.FAINT, Look.SPENT] else 0.0)
	mat.set_shader_parameter(
		&"light", 0.5 if look == Look.FAINT else 0.4 if look == Look.SPENT else 1.0
	)


# ---- o desenho ----


func _draw() -> void:
	if agent == null or _items.is_empty():
		return
	_draw_top()
	_draw_person()
	_draw_bench()
	_draw_paths()
	_draw_basics()
	_draw_gas()
	_draw_strip()
	_draw_foot()


func _draw_top() -> void:
	if members.size() > 1 and not KeyBinds.on_touch:
		_cap(80.0, 80.0, "LB" if KeyBinds.on_pad else "Q")
		_cap(_tab(members.size()).position.x, 80.0, "RB" if KeyBinds.on_pad else "E")
	for i: int in members.size():
		if is_instance_valid(members[i]):
			_draw_tab(members[i], _tab(i))
	var money: String = "$ %d" % agent.wallet.money
	_say(money, RIGHT, 78.0, 36.0, 36.0, Coin.COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
	var left: float = RIGHT - _wide(money, 36.0) - 44.0
	_say(place, left, 78.0, 36.0, 36.0, MenuStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT)


func _tab(index: int) -> Rect2:
	var left: float = TABS.x if members.size() > 1 and not KeyBinds.on_touch else 88.0
	return Rect2(Vector2(left + index * TAB_STEP, TABS.y), TAB)


func _draw_tab(member: AgentCube, where: Rect2) -> void:
	var here: bool = member == agent
	var left: int = _seconds_of(member)
	var lost: bool = squad != null and squad.is_lost(member)
	if left >= 0 or lost:
		var fill: StyleBoxFlat = MenuStyle.chip_box(DOWN_FILL, 0, DOWN_FILL)
		draw_style_box(fill, _scaled(where))
	if here:
		var brush: Rect2 = where.grow_individual(8.0, 2.0, 14.0, 2.0)
		draw_texture_rect(MenuStyle.STROKE, _scaled(brush), false, MenuStyle.PURPLE)
	var ink: Color = MenuStyle.INK if here else MenuStyle.DIM
	var digit: String = str(member.number())
	var wide: float = _wide(digit, 52.0)
	if left >= 0:
		var time: String = str(left)
		var from: float = where.get_center().x - (wide + 10.0 + _wide(time, 34.0)) * 0.5
		_say(digit, from, where.position.y, TAB.y, 52.0, MenuStyle.INK if here else DOWN_INK)
		_say(time, from + wide + 10.0, where.position.y, TAB.y, 34.0, MenuStyle.INK)
		return
	var figure: Texture2D = member.shot.magazine.data.figure
	var tall: float = 21.0
	var across: float = figure.get_width() * tall / figure.get_height()
	if across > 66.0:
		tall *= 66.0 / across
		across = 66.0
	var x: float = where.get_center().x - (wide + 10.0 + across) * 0.5
	var faint: float = 0.4 if lost else 1.0
	_say(digit, x, where.position.y, TAB.y, 52.0, Color(DOWN_INK if lost else ink, faint))
	var at: Rect2 = Rect2(x + wide + 10.0, where.get_center().y - tall * 0.5, across, tall)
	var light: float = 1.0 if here else 0.65 * faint
	draw_texture_rect(figure, _scaled(at), false, Color(1.0, 1.0, 1.0, light))


func _draw_person() -> void:
	for i: int in 5:
		var y: float = PHOTO.position.y + 48.0 + i * 118.0
		_line(PHOTO.position.x, y, PHOTO.size.x)
		_line(PHOTO.position.x, y + 59.0, 40.0)
		_line(PHOTO.end.x - 40.0, y + 59.0, 40.0)
		_say(str(120 - i * 20), PHOTO.position.x + 12.0, y - 29.0, 0.0, 25.0, Color(RULER, 0.8))
	if chosen == &"life":
		_frame_box(PHOTO)
	var ink: Color = MenuStyle.INK
	_say(str(agent.number()), 129.0, 776.0, 124.0, 150.0, ink, HORIZONTAL_ALIGNMENT_CENTER)
	HudDraw.patch(self, _scaled(Rect2(182.0, 852.0, 46.0, 46.0)), agent.tag.substr(1), ink)
	var low: bool = HudDraw.is_low(agent)
	var now: String = str(AgentSheet.life_now(agent))
	_say(now, 246.0, 836.0, 46.0, 46.0, HudDraw.RED.lightened(0.25) if low else ink)
	var after: float = 246.0 + _wide(now, 46.0) + 6.0
	_say("/%d" % AgentSheet.max_life(agent), after, 846.0, 40.0, 24.0, MenuStyle.DIM)
	var limit: float = HudDraw.limit(agent)
	var life: Color = HudDraw.RED if low else HudDraw.LIFE
	var tube: Rect2 = _scaled(Rect2(246.0, 884.0, 264.0, 20.0))
	HudDraw.bar(self, tube, HudDraw.part(agent), limit, 10, life)
	if AgentSheet.taken(agent) <= 0:
		return
	var swatch: Rect2 = _scaled(Rect2(80.0, 932.0, 22.0, 16.0))
	HudDraw.bar(self, swatch.grow(-1.0), 0.0, 0.0, 1, life)
	var lost: String = "o gás levou %d" % AgentSheet.taken(agent)
	_say(lost, 114.0, 926.0, 28.0, 24.0, TAKEN_INK)


func _line(x: float, y: float, wide: float) -> void:
	draw_rect(_scaled(Rect2(x, y, wide, 3.0)), RULER)


func _draw_bench() -> void:
	for spot: StringName in [&"weapon", &"gear", &"finisher"]:
		if chosen == spot:
			_glow_box(_boxes[spot])
	var ink: Color = MenuStyle.INK
	_say(_items[&"weapon"].title, 566.0, 352.0, 0.0, 27.0, ink)
	var mag: WeaponMagazine = agent.shot.magazine
	var low: bool = mag.rounds <= mag.data.magazine_size * LOW_AMMO
	var rounds: String = str(mag.rounds)
	_say(rounds, 1016.0, 204.0, 78.0, 78.0, HudDraw.RED.lightened(0.25) if low else ink)
	var after: float = 1016.0 + _wide(rounds, 78.0)
	_say("/%d" % mag.data.magazine_size, after, 230.0, 60.0, 32.0, PALE)
	if mag.reserve >= 0:
		_say("+%d" % mag.reserve, 1020.0, 284.0, 0.0, 36.0, PALE)
	_seam(566.0, 404.0, 576.0)
	_seam(566.0, 576.0, 576.0)
	_beside(_items[&"gear"], Rect2(710.0, 420.0, 138.0, 136.0))
	_beside(_items[&"finisher"], Rect2(1006.0, 420.0, 146.0, 136.0))
	for i: int in AgentSheet.KIT.size():
		var spot: StringName = StringName("kit%d" % i)
		var one: SheetItem = _items[spot]
		if chosen == spot:
			_glow_box(_boxes[spot])
		var words: PackedStringArray = _in_two(one.title)
		for k: int in words.size():
			var y: float = 704.0 + k * 22.0
			var middle: float = 610.0 + i * 122.0
			var faint: Color = ink if one.has else Color(ink, 0.55)
			if one.has:
				_edge(words[k], middle, y, 22.0, 20.0)
			_say(words[k], middle, y, 22.0, 20.0, faint, HORIZONTAL_ALIGNMENT_CENTER)


## O nome ao lado da figura, em até duas linhas no meio da altura dela.
func _beside(what: SheetItem, where: Rect2) -> void:
	var words: PackedStringArray = _in_two(what.title)
	var top: float = where.get_center().y - words.size() * 16.0 + 14.0
	var ink: Color = MenuStyle.INK if what.has else Color(MenuStyle.INK, 0.55)
	for k: int in words.size():
		var tall: float = 27.0 * minf(1.0, where.size.x / _wide(words[k], 27.0))
		_say(words[k], where.position.x, top + k * 32.0, 32.0, tall, ink)


func _draw_paths() -> void:
	for i: int in 3:
		var spot: StringName = StringName("path%d" % i)
		var one: SheetItem = _items[spot]
		var where: Rect2 = _boxes[spot]
		var here: bool = chosen == spot
		var edge: Color = MenuStyle.LILAC if here else Color(MenuStyle.INK, 0.2)
		var fill: Color = CHOSEN if here else MenuStyle.DARK
		draw_style_box(MenuStyle.chip_box(edge, 2 if here else 1, fill), _scaled(where))
		if here:
			var brush: Rect2 = Rect2(where.position.x - 10.0, 294.0, 220.0, 38.0)
			draw_texture_rect(MenuStyle.STROKE, _scaled(brush), false, MenuStyle.PURPLE)
		var ink: Color = MenuStyle.INK if one.has or here else MenuStyle.DIM
		var tall: float = 24.0 * minf(1.0, 180.0 / _wide(one.title, 24.0))
		var middle: float = where.get_center().x
		_say(one.title, middle, 302.0, 28.0, tall, ink, HORIZONTAL_ALIGNMENT_CENTER)
		var across: float = one.levels * 39.0 - 5.0
		_pips(one, Vector2(middle - across * 0.5, 341.0), Vector2(34.0, 8.0))


func _draw_basics() -> void:
	for i: int in 4:
		var spot: StringName = StringName("basic%d" % i)
		var one: SheetItem = _items[spot]
		var where: Rect2 = _boxes[spot]
		if chosen == spot:
			_glow_box(where)
		var ink: Color = MenuStyle.INK if one.has else MenuStyle.DIM
		_say(one.title, 1272.0, where.position.y, 44.0, 27.0, ink)
		_say(one.short, RIGHT, where.position.y, 44.0, 25.0, ink, HORIZONTAL_ALIGNMENT_RIGHT)
		var wide: float = (282.0 - 6.0 * (one.levels - 1)) / one.levels
		for k: int in one.levels:
			var bar: Rect2 = Rect2(1444.0 + k * (wide + 6.0), where.position.y + 13.0, wide, 18.0)
			_tube(bar, k < one.level)
	_seam(LEFT, 578.0, 612.0)


## Um gomo cheio, com luz em cima e sombra embaixo, ou vazio.
func _tube(where: Rect2, full: bool) -> void:
	draw_rect(_scaled(where.grow(2.0)), MenuStyle.OUTLINE)
	draw_rect(_scaled(where), HudDraw.LIFE if full else EMPTY)
	if not full:
		return
	var strip: Vector2 = Vector2(where.size.x, where.size.y * 0.28)
	draw_rect(_scaled(Rect2(where.position, strip)), Color(1.0, 1.0, 1.0, 0.7))
	draw_rect(
		_scaled(Rect2(where.end - strip * Vector2(1.0, 0.7), strip * Vector2(1.0, 0.7))),
		Color(0.0, 0.0, 0.0, 0.2)
	)


func _draw_gas() -> void:
	for spot: StringName in [&"gas", &"power", &"bodytype"]:
		if chosen == spot:
			_glow_box(_boxes[spot])
	var power: SheetItem = _items[&"power"]
	var ink: Color = Color(0.82, 0.55, 1.0) if agent.gas.is_active() else MenuStyle.INK
	_say(power.title.to_upper(), 1500.0, 606.0, 46.0, 46.0, ink if power.has else MenuStyle.DIM)
	if _items.has(&"disease"):
		var where: Rect2 = _boxes[&"disease"]
		var tag: StyleBoxFlat = MenuStyle.chip_box(MenuStyle.INK, 0, HudDraw.RED)
		if chosen == &"disease":
			tag.border_color = MenuStyle.LILAC
			tag.set_border_width_all(2)
		tag.set_corner_radius_all(3)
		draw_style_box(tag, _scaled(where))
		var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
		var name_line: String = _items[&"disease"].title.to_upper()
		_say(name_line, where.get_center().x, 672.0, 28.0, 27.0, MenuStyle.INK, middle)
	var body: String = _items[&"bodytype"].title.to_lower()
	var room: Rect2 = _boxes[&"bodytype"].grow_individual(-6.0, 0.0, -6.0, 0.0)
	var tall: float = 27.0 * minf(1.0, room.size.x / _wide(body, 27.0))
	_say(body, room.position.x, 668.0, 40.0, tall, MenuStyle.DIM)
	_draw_reactions()


## As que o corpo já teve, em roxo; as que ainda cabem são só o contorno em fita.
func _draw_reactions() -> void:
	var x: float = REACTIONS.position.x
	for i: int in AgentSheet.MAX_REACTIONS:
		var spot: StringName = StringName("reaction%d" % i)
		if not _items.has(spot):
			_tape(Rect2(x, REACTIONS.position.y, EMPTY_REACTION, REACTIONS.size.y))
			x += EMPTY_REACTION + 8.0
			continue
		var where: Rect2 = _boxes[spot]
		var here: bool = chosen == spot
		var edge: Color = MenuStyle.LILAC if here else Color(MenuStyle.LILAC, 0.45)
		var fill: Color = MenuStyle.PURPLE if here else CHOSEN
		draw_style_box(MenuStyle.chip_box(edge, 2 if here else 1, fill), _scaled(where))
		var line: String = _items[spot].title
		var tall: float = 24.0 * minf(1.0, (where.size.x - 12.0) / _wide(line, 24.0))
		_say(
			line,
			where.get_center().x,
			where.position.y,
			where.size.y,
			tall,
			MenuStyle.INK,
			HORIZONTAL_ALIGNMENT_CENTER
		)
		x = where.end.x + 8.0


func _tape(where: Rect2) -> void:
	var box_line: StyleBoxFlat = MenuStyle.chip_box(
		Color(MenuStyle.INK, 0.22), 1, Color.TRANSPARENT
	)
	draw_style_box(box_line, _scaled(where.grow(-2.0)))


## O escolhido, escrito por extenso.
func _draw_strip() -> void:
	draw_style_box(MenuStyle.chip_box(STRIP_FILL, 0, STRIP_FILL), _scaled(STRIP))
	var one: SheetItem = _items[chosen]
	_say(one.title, EFFECT_LEFT, 800.0, 40.0, 40.0, MenuStyle.INK)
	if one.levels > 0:
		var x: float = EFFECT_LEFT + _wide(one.title, 40.0) + 31.0
		_pips(one, Vector2(x, 816.0), Vector2(34.0, 10.0))
	var tall: float = 44.0 * minf(1.0, GAIN_ROOM / maxf(_wide(one.gain, 44.0), 1.0))
	var ink: Color = MenuStyle.LILAC if one.has else MenuStyle.DIM
	_say(one.gain, 1790.0, 822.0, 44.0, tall, ink, HORIZONTAL_ALIGNMENT_RIGHT)
	var left: float = EFFECT_LEFT + _cap_room(one.action)
	if _cap_text(one.action):
		_cap(EFFECT_LEFT, 862.0, _cap_text(one.action))
	var room: float = 1790.0 - _wide(one.gain, tall) - 36.0 - left
	_write_effect(one.effect, left, room)


## Uma linha, na altura da tecla; o que não cabe desce para a segunda.
func _write_effect(text: String, left: float, room: float) -> void:
	var font_size: int = roundi(26.0 * PART)
	var line: float = MenuStyle.TEXT.get_height(font_size)
	var whole: Vector2 = MenuStyle.TEXT.get_multiline_string_size(
		text, HORIZONTAL_ALIGNMENT_LEFT, room * PART, font_size
	)
	var lines: int = clampi(roundi(whole.y / line), 1, 2)
	var top: float = 880.0 * PART - lines * line * 0.5
	draw_multiline_string(
		MenuStyle.TEXT,
		Vector2(left * PART, top + MenuStyle.TEXT.get_ascent(font_size)),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		room * PART,
		font_size,
		2,
		MenuStyle.INK
	)


func _draw_foot() -> void:
	var cap: String = "B" if KeyBinds.on_pad else KeyBinds.short(&"inventory", false)
	_cap(534.0, FOOT, "X" if KeyBinds.on_touch else cap)
	var after: float = 534.0 + KeyCap.width(cap, CAP * PART, 12) / PART + 12.0
	_say("Fechar", after, FOOT, CAP, 28.0, MenuStyle.INK)
	for spot: StringName in [&"dodge", &"ability"]:
		var one: SheetItem = _items[spot]
		var where: Rect2 = _boxes[spot]
		if chosen == spot:
			_glow_box(where)
		var x: float = where.position.x + 12.0
		if _cap_text(one.action):
			_cap(x, FOOT, _cap_text(one.action))
		_say(one.title, x + _cap_room(one.action), FOOT, CAP, 28.0, MenuStyle.INK)


# ---- traços, em medidas do desenho ----


static func _scaled(where: Rect2) -> Rect2:
	return Rect2(where.position * PART, where.size * PART)


static func _at(x: float, y: float) -> Vector2:
	return Vector2(x, y) * PART


static func _wide(text: String, tall: float) -> float:
	return MenuStyle.wide(text, roundi(tall * PART)) / PART


## Uma linha dentro de uma faixa que começa em `top` e tem `line` de altura; zero = a da letra.
func _say(
	text: String,
	x: float,
	top: float,
	line: float,
	tall: float,
	color: Color,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT
) -> void:
	draw_string(
		MenuStyle.HEAVY,
		_start(text, x, top, line, tall, align),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		roundi(tall * PART),
		color
	)


## Contorno preto para a letra em cima da bancada.
func _edge(text: String, middle: float, top: float, line: float, tall: float) -> void:
	var at: Vector2 = _start(text, middle, top, line, tall, HORIZONTAL_ALIGNMENT_CENTER)
	draw_string_outline(
		MenuStyle.HEAVY,
		at,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		roundi(tall * PART),
		4,
		Color(MenuStyle.OUTLINE, 0.8)
	)


static func _start(
	text: String, x: float, top: float, line: float, tall: float, align: HorizontalAlignment
) -> Vector2:
	var font_size: int = roundi(tall * PART)
	var high: float = MenuStyle.HEAVY.get_height(font_size)
	var room: float = line * PART if line > 0.0 else high
	var left: float = x * PART
	var wide: float = MenuStyle.wide(text, font_size)
	if align == HORIZONTAL_ALIGNMENT_RIGHT:
		left -= wide
	elif align == HORIZONTAL_ALIGNMENT_CENTER:
		left -= wide * 0.5
	return Vector2(left, top * PART + (room - high) * 0.5 + MenuStyle.HEAVY.get_ascent(font_size))


func _cap(x: float, y: float, text: String) -> void:
	var wide: float = KeyCap.width(text, CAP * PART, 12)
	KeyCap.paint(self, Rect2(_at(x, y), Vector2(wide, CAP * PART)), text, 12)


func _pips(what: SheetItem, at: Vector2, each: Vector2) -> void:
	for i: int in what.levels:
		var bar: Rect2 = Rect2(at + Vector2(i * (each.x + 5.0), 0.0), each)
		draw_rect(_scaled(bar), Color(MenuStyle.INK, 1.0 if i < what.level else 0.2))


func _seam(x: float, y: float, wide: float) -> void:
	draw_rect(_scaled(Rect2(x, y, wide, 2.0)), Color(MenuStyle.INK, 0.16))


func _glow_box(where: Rect2) -> void:
	var fill: Color = Color(MenuStyle.PURPLE, 0.32)
	draw_style_box(MenuStyle.chip_box(MenuStyle.LILAC, 2, fill), _scaled(where))


func _frame_box(where: Rect2) -> void:
	draw_style_box(
		MenuStyle.chip_box(MenuStyle.LILAC, 2, Color.TRANSPARENT), _scaled(where.grow(4.0))
	)


## Nome em até duas linhas, partido onde fica mais parelho.
static func _in_two(text: String) -> PackedStringArray:
	var words: PackedStringArray = text.split(" ")
	if words.size() < 2:
		return words
	var best: PackedStringArray = [text]
	var least: int = text.length() + 1
	for i: int in range(1, words.size()):
		var up: String = " ".join(words.slice(0, i))
		var down: String = " ".join(words.slice(i))
		if maxi(up.length(), down.length()) < least:
			least = maxi(up.length(), down.length())
			best = [up, down]
	return best
