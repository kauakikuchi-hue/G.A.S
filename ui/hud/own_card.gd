class_name OwnCard
extends HudCard
## O cartão de quem esta tela comanda: número e grau, vida, gás, arma e a espera da tecla E.

const NUMBER: int = 70
const BIG: int = 30
const MID: int = 28
const SMALL: int = 14
const TINY: int = 13
const PATCH: Rect2 = Rect2(59.0, 46.0, 22.0, 22.0)
## Tudo que não é o número começa nesta coluna.
const LEFT: float = 94.0
const RIGHT: float = 308.0
const BAR: Rect2 = Rect2(LEFT, 36.0, RIGHT - LEFT, 13.0)
const CHUNKS: int = 10
const WEAPON: Rect2 = Rect2(LEFT, 56.0, 46.0, 27.0)
const AMMO: Vector2 = Vector2(LEFT + 53.0, 81.0)
const ABILITY: Rect2 = Rect2(RIGHT - 28.0, 56.0, 28.0, 27.0)
const PIP_STEP: float = 15.0
const NAME_ROOM: float = 72.0
const LIT: Color = Color(0.82, 0.55, 1.0)
## Fração do pente em que o número fica vermelho.
const LOW_AMMO: float = 0.3
## Quanto da barra a parte clara perde por segundo.
const DRAIN: float = 0.5
const GRENADE: Texture2D = preload("res://ui/hud/figures/grenade.png")
const RADIO: Texture2D = preload("res://ui/hud/figures/radio.png")

var _ghost: float = 1.0
var _drawn: AgentCube


func agent() -> AgentCube:
	return squad.party.viewed() if squad else null


func _process(delta: float) -> void:
	var who: AgentCube = agent()
	if who == null:
		return
	_ghost = maxf(part(), _ghost - DRAIN * delta) if who == _drawn else part()
	_drawn = who
	super(delta)


## Tocar no cartão abre o inventário; em cima das balas, continua recarregando. O clique do mouse só
## vale fora da luta: nela, ele é tiro.
func _input(event: InputEvent) -> void:
	if agent() == null:
		return
	var taps: bool = _is_tap(event) and not _is_on_ammo(event)
	if not taps and (not InventoryScreen.is_click(event, self) or agent().in_fight):
		return
	if InventoryScreen.open(get_parent(), squad):
		get_viewport().set_input_as_handled()


func _is_on_ammo(event: InputEvent) -> bool:
	var button: TouchButton = get_node_or_null("ReloadTouch") as TouchButton
	if button == null or not button.visible:
		return false
	return button._contains((event as InputEventScreenTouch).position)


func number_text() -> String:
	return str(agent().number())


func grade_text() -> String:
	return agent().tag.substr(1)


## Um fio de vida nunca aparece como zero.
func life_text() -> String:
	return str(ceili(agent().damageable.health))


func limit_text() -> String:
	return "/%d" % roundi(agent().damageable.max_health)


func part() -> float:
	return HudDraw.part(agent())


func limit() -> float:
	return HudDraw.limit(agent())


func uses() -> int:
	return agent().gas.state.uses_left


## O poder só é conhecido depois do primeiro uso.
func power_text() -> String:
	var state: GasState = agent().gas.state
	return state.power.display_name.to_upper() if state.revealed else "?"


func disease_text() -> String:
	var disease: Disease = agent().gas.state.disease
	return disease.display_name.to_upper() if disease else ""


func ammo_text() -> String:
	return str(_magazine().rounds)


func magazine_text() -> String:
	return "/%d" % _magazine().data.magazine_size


func reserve_text() -> String:
	return "+%d" % _magazine().reserve if _magazine().reserve >= 0 else ""


## Quanto da espera da tecla E já passou; -1 se este agente não tem nada que espere.
func ability_part() -> float:
	var ability: AgentAbility = HudDraw.ability(agent())
	return ability.readiness() if ability.has_wait() else -1.0


func seconds() -> int:
	return HudDraw.seconds(squad, agent())


func _magazine() -> WeaponMagazine:
	return agent().shot.magazine


## A vida baixa pulsa.
func _beat() -> float:
	return 0.7 + 0.3 * sin(Time.get_ticks_msec() / 110.0) if HudDraw.is_low(agent()) else 1.0


func _face() -> Array:
	var who: AgentCube = agent()
	var life: Damageable = who.damageable
	var gas: GasState = who.gas.state
	var mag: WeaponMagazine = who.shot.magazine
	return [
		who.tag,
		HudDraw.stripe(who),
		life.health,
		life.max_health,
		gas.max_fraction,
		_ghost,
		snappedf(_beat(), NOTCH),
		gas.uses_left,
		gas.revealed,
		gas.power,
		gas.disease,
		who.gas.is_active(),
		mag.data,
		mag.rounds,
		mag.reserve,
		snappedf(ability_part(), NOTCH),
		who.is_down(),
		HudDraw.seconds(squad, who),
	]


func _draw() -> void:
	if agent() == null:
		return
	var down: bool = agent().is_down()
	var fill: Color = HudDraw.WOUND if down else Color(MenuStyle.PAPER, 0.92)
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), HudDraw.stripe(agent()), fill)
	HudDraw.text(self, Vector2(17.0, 66.0), number_text(), NUMBER, MenuStyle.INK)
	HudDraw.patch(self, PATCH, grade_text(), MenuStyle.INK)
	_draw_life()
	_draw_gas()
	if down:
		_draw_clock()
		return
	_draw_weapon()
	_draw_ability()


func _draw_life() -> void:
	var low: bool = HudDraw.is_low(agent())
	var ink: Color = HudDraw.RED.lightened(0.25) if low else MenuStyle.INK
	HudDraw.text(self, Vector2(LEFT, 29.0), life_text(), BIG, ink)
	var after: float = LEFT + MenuStyle.wide(life_text(), BIG) + 4.0
	HudDraw.text(self, Vector2(after, 28.5), limit_text(), SMALL, MenuStyle.DIM)
	var color: Color = Color(HudDraw.RED if low else HudDraw.LIFE, _beat())
	HudDraw.bar(self, BAR, part(), limit(), CHUNKS, color, _ghost)


## As cápsulas no canto e, ao lado, o poder e a doença que o gás deixou.
func _draw_gas() -> void:
	var total: int = maxi(agent().gas.state.settings.uses_per_mission, uses())
	var first: float = RIGHT - total * PIP_STEP + PIP_STEP - HudDraw.PIP.x
	for i: int in total:
		HudDraw.pip(self, Vector2(first + i * PIP_STEP, 8.0), i < uses())
	var edge: float = first - 8.0
	if not agent().gas.state.revealed:
		var c: Vector2 = Vector2(edge - 10.0, 18.0)
		draw_arc(c, 9.0, 0.0, TAU, 32, HudDraw.SCRATCH, 1.6, true)
		var middle: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
		var at: Vector2 = c + Vector2(-10.0, 5.5)
		draw_string(MenuStyle.HEAVY, at, power_text(), middle, 20.0, 15, MenuStyle.INK)
		return
	var sick: String = disease_text()
	var ink: Color = LIT if agent().gas.is_active() else MenuStyle.INK
	_right(power_text(), edge, 15.0 if sick else 23.0, TINY if sick else SMALL, ink)
	if sick:
		var wide: float = MenuStyle.wide(sick, TINY) + 8.0
		var tag: Rect2 = Rect2(edge - wide, 18.0, wide, 15.0)
		draw_style_box(MenuStyle.chip_box(HudDraw.RED, 0, HudDraw.RED), tag)
		_right(sick, edge - 4.0, 30.0, TINY, MenuStyle.INK)


func _right(line: String, edge: float, y: float, font_size: int, color: Color) -> void:
	var fitted: int = MenuStyle.fit(line, font_size, NAME_ROOM)
	var at: Vector2 = Vector2(edge - MenuStyle.wide(line, fitted), y)
	HudDraw.text(self, at, line, fitted, color)


func _draw_weapon() -> void:
	var data: WeaponData = _magazine().data
	HudDraw.picture(self, data.figure, WEAPON, MenuStyle.INK)
	var low: bool = _magazine().rounds <= data.magazine_size * LOW_AMMO
	var ink: Color = HudDraw.RED.lightened(0.25) if low else MenuStyle.INK
	HudDraw.text(self, AMMO, ammo_text(), MID, ink)
	var x: float = AMMO.x + MenuStyle.wide(ammo_text(), MID) + 3.0
	for line: String in [magazine_text(), reserve_text()]:
		HudDraw.text(self, Vector2(x, AMMO.y - 0.5), line, SMALL, MenuStyle.DIM)
		x += MenuStyle.wide(line, SMALL) + 6.0


func _draw_ability() -> void:
	var ready: float = ability_part()
	if ready < 0.0:
		return
	if agent().number() == Squad.MEDIC:
		HudDraw.cross(self, ABILITY.get_center(), 12.0, HudDraw.HEAL, ready)
		return
	var figure: Texture2D = RADIO if agent().number() == 3 else GRENADE
	HudDraw.picture(self, figure, ABILITY, MenuStyle.INK, ready)


func _draw_clock() -> void:
	if seconds() < 0:
		return
	HudDraw.cross(self, WEAPON.position + Vector2(12.0, 14.0), 11.0, MenuStyle.INK)
	HudDraw.text(self, Vector2(LEFT + 30.0, AMMO.y), str(seconds()), MID, MenuStyle.INK)
