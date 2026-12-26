class_name AllyCard
extends HudCard
## O cartão de um aliado: número, grau, arma e vida. Caído, fica vermelho com os segundos que
## restam. Tocar nele passa o comando para aquele agente.

const NUMBER: int = 36
const PATCH: Rect2 = Rect2(38.0, 21.0, 15.0, 15.0)
const ICON: Rect2 = Rect2(59.0, 8.0, 51.0, 24.0)
const BAR: Rect2 = Rect2(14.0, 42.0, 96.0, 7.0)
const CHUNKS: int = 5

## Qual dos quatro aliados, na ordem dos números.
@export var slot: int = 0


func agent() -> AgentCube:
	if squad == null:
		return null
	var own: AgentCube = squad.party.viewed()
	var others: Array[AgentCube] = []
	for other: AgentCube in squad.members:
		if other != own:
			others.append(other)
	others.sort_custom(func(a: AgentCube, b: AgentCube) -> bool: return a.number() < b.number())
	return others[slot] if slot < others.size() else null


func _input(event: InputEvent) -> void:
	if agent() == null or not _is_tap(event):
		return
	if Online.on():
		Online.tap(StringName("member_%d" % agent().number()))
	else:
		squad.control.take_number(agent().number())


func part() -> float:
	return HudDraw.part(agent())


func seconds() -> int:
	return HudDraw.seconds(squad, agent())


## Não dá mais para levantar nesta missão.
func is_lost() -> bool:
	return squad.is_lost(agent())


## Quanto da espera da cura já passou; -1 para quem não cura.
func ability_part() -> float:
	return HudDraw.ability(agent()).readiness() if agent().number() == Squad.MEDIC else -1.0


func _face() -> Array:
	var who: AgentCube = agent()
	if who == null:
		return []
	var wait: float = HudDraw.ability(who).readiness() if who.number() == Squad.MEDIC else -1.0
	return [
		who.tag,
		HudDraw.stripe(who),
		HudDraw.part(who),
		HudDraw.limit(who),
		HudDraw.seconds(squad, who),
		squad.is_lost(who),
		snappedf(wait, NOTCH),
		who.shot.magazine.data,
	]


func _draw() -> void:
	var who: AgentCube = agent()
	if who == null:
		return
	var waits: bool = seconds() >= 0
	var ink: Color = Color(MenuStyle.INK, 0.35 if is_lost() else 1.0)
	var side: Color = HudDraw.RED if waits or is_lost() else HudDraw.stripe(who)
	var fill: Color = HudDraw.WOUND if waits else Color(MenuStyle.PAPER, 0.88)
	HudDraw.plate(self, Rect2(Vector2.ZERO, size), Color(side, ink.a), fill)
	HudDraw.text(self, Vector2(13.0, 36.0), str(who.number()), NUMBER, ink)
	HudDraw.patch(self, PATCH, who.tag.substr(1), Color(ink, ink.a * 0.85))
	if waits:
		HudDraw.cross(self, Vector2(71.0, 21.0), 9.0, ink)
		HudDraw.text(self, Vector2(84.0, 30.0), str(seconds()), 25, ink)
	elif who.number() == Squad.MEDIC and not is_lost():
		HudDraw.cross(self, Vector2(84.0, 20.0), 11.0, HudDraw.HEAL, ability_part())
	else:
		HudDraw.picture(self, who.shot.magazine.data.figure, ICON, ink)
	var color: Color = HudDraw.RED if HudDraw.is_low(who) else HudDraw.LIFE
	HudDraw.bar(self, BAR, part(), HudDraw.limit(who), CHUNKS, color)
