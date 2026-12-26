class_name KeyTag
extends HudCard
## Em cima do meu cartão: a tecla e o nome do que ela faz. Hoje o 1 (formação) e o 3 (rádio e o que
## ele aprendeu). O que pede segurar enche enquanto a tecla está apertada.

const LETTER: int = 15
const CAP: float = 19.0
const PAD: float = 8.0
const HOLD: String = "segure"

var radio: HeroRadio


func agent() -> AgentCube:
	return squad.party.viewed() if squad else null


## O nome do que o toque na tecla faz; vazio se nada.
func tap_text() -> String:
	var who: AgentCube = agent()
	if who.number() == Squad.LEADER:
		return "FORMAÇÃO"
	if who.number() != HeroRadio.CALLER:
		return ""
	var known: PackedStringArray = PackedStringArray()
	if who.skills.value(&"jam") > 0.0:
		known.append("CHOQUE")
	if who.skills.value(&"base") > 0.0:
		known.append("REFORÇO")
	return " + ".join(known)


func hold_text() -> String:
	if agent().number() != HeroRadio.CALLER or radio == null or not radio.is_useful():
		return ""
	return "RÁDIO"


func _process(delta: float) -> void:
	var who: AgentCube = agent()
	visible = (
		size.y > 0.0 and who != null and not who.is_down() and (tap_text() + hold_text()) != ""
	)
	if visible:
		super(delta)


func _face() -> Array:
	var ability: AgentAbility = HudDraw.ability(agent())
	return [
		tap_text(),
		hold_text(),
		KeyBinds.short(&"ability"),
		snappedf(ability.hold_part(), NOTCH),
		snappedf(ability.readiness(), NOTCH),
	]


func _draw() -> void:
	if agent() == null:
		return
	var x: float = 0.0
	if tap_text():
		x = _tag(x, "", tap_text(), HudDraw.ability(agent()).readiness(), MenuStyle.INK) + 6.0
	if hold_text():
		_tag(x, HOLD, hold_text(), HudDraw.ability(agent()).hold_part(), GasFx.TECH)


## Uma placa com a tecla, o modo e o nome. `part` enche a linha de baixo. Devolve onde acaba.
func _tag(x: float, mode: String, word: String, part: float, color: Color) -> float:
	var key: String = KeyBinds.short(&"ability")
	var cap: float = KeyCap.width(key, CAP, LETTER - 2)
	var mode_wide: float = 0.0
	if mode:
		mode_wide = MenuStyle.TEXT.get_string_size(mode, 0, -1, 13).x + 6.0
	var wide: float = PAD * 3.0 + cap + mode_wide + MenuStyle.wide(word, LETTER)
	var box: Rect2 = Rect2(x, 0.0, wide, size.y)
	draw_style_box(MenuStyle.chip_box(MenuStyle.OUTLINE, 2, Color(MenuStyle.PAPER, 0.92)), box)
	KeyCap.paint(self, Rect2(x + PAD, (size.y - CAP) * 0.5, cap, CAP), key, LETTER - 2)
	var at: Vector2 = Vector2(x + PAD * 2.0 + cap, size.y * 0.5 + 5.5)
	if mode:
		draw_string(MenuStyle.TEXT, at, mode, 0, -1, 13, MenuStyle.DIM)
	HudDraw.text(self, at + Vector2(mode_wide, 0.0), word, LETTER, MenuStyle.INK)
	if part > 0.0 and part < 1.0:
		draw_rect(Rect2(x + 3.0, size.y - 4.0, (wide - 6.0) * part, 2.5), color)
	return box.end.x
