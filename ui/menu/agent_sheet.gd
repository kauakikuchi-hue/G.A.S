class_name AgentSheet
extends RefCounted
## A ficha de um agente: tudo o que ele tem agora, escrito. O inventário só desenha o que sai
## daqui, e nada aqui muda o jogo.

const UNKNOWN: String = "?"
const SQUAD: SquadData = preload("res://data/squad.tres")
## O que se compra e dura até o fim da missão. O resto da loja age na hora da compra.
const KIT: Array[ShopItem] = [
	preload("res://data/item_vest.tres"),
	preload("res://data/item_piercing.tres"),
	preload("res://data/item_boots.tres"),
	preload("res://data/item_filter.tres"),
	preload("res://data/item_fast_reload.tres"),
]
const BIG_WAIT: Array[StringName] = [&"base", &"jam"]
const ON_KEY: String = "E: "
## O que cada poder faz, pelo nome que o jogo mostra.
const POWERS: Dictionary[String, String] = {
	"Descarga": "Raios saltam sozinhos no inimigo mais perto",
	"Vulto": "Corre mais, esquiva sem espera e fere quem atravessa",
	"Rastro": "O caminho andado fica coberto de gás que fere, aliado também",
	"Pulso": "Ondas empurram e atordoam em volta, aliado também",
	"Casca": "A pele endurece e quase nenhum dano entra",
	"Arrasto": "Puxa tudo em volta para perto, aliado também",
	"Névoa": "Os inimigos quase não enxergam você",
	"Sangria": "Suga a vida dos inimigos colados em você",
}
## O que cada número tem de só dele antes de aprender qualquer coisa.
const TOOLS: Dictionary[int, String] = {2: "Luneta", 3: "Rádio", 4: "Rifle"}
const MAX_REACTIONS: int = 5


static func role(agent: AgentCube) -> RoleData:
	return RoleData.of_number(agent.number())


## A vida inteira deste corpo. Na base o que se aprendeu ainda não foi vestido; aqui já conta.
static func whole_life(agent: AgentCube) -> float:
	return agent.stats.max_health + agent.skills.value(&"front") + agent.skills.value(&"health")


static func max_life(agent: AgentCube) -> int:
	return roundi(whole_life(agent) * agent.gas.state.max_fraction)


## Um fio de vida nunca aparece como zero.
static func life_now(agent: AgentCube) -> int:
	var life: Damageable = agent.damageable
	return ceili(max_life(agent) * clampf(life.health / maxf(life.max_health, 1.0), 0.0, 1.0))


## Vida máxima que o gás já levou.
static func taken(agent: AgentCube) -> int:
	return roundi(whole_life(agent)) - max_life(agent)


## De onde vem a vida, parte por parte.
static func life(agent: AgentCube) -> SheetItem:
	var parts: PackedStringArray = ["%d de recruta" % roundi(agent.stats.max_health)]
	var tree: SkillTree = SkillTree.load_tree()
	for id: StringName in [&"front", &"health"]:
		var got: float = agent.skills.learned.value(id)
		if got > 0.0:
			parts.append("+%d %s" % [roundi(got), tree.find(id).display_name])
	for item: ShopItem in KIT:
		if item.boost in [&"front", &"health"] and agent.skills.boosts.has(item.boost):
			parts.append("+%d %s" % [roundi(agent.skills.boosts[item.boost]), item.display_name])
	if taken(agent) > 0:
		parts.append("-%d do gás" % taken(agent))
	var gain: String = "%d de %d" % [life_now(agent), max_life(agent)]
	return SheetItem.make("Vida", "  ".join(parts), gain)


static func weapon(agent: AgentCube) -> SheetItem:
	var mag: WeaponMagazine = agent.shot.magazine
	var data: WeaponData = mag.data
	var each: String = " por bala" if data.reloads_per_round else ""
	var effect: String = "Recarga de %s%s" % [_seconds(mag.reload_frames()), each]
	if data.reserve_size < 0:
		effect += ", bala de reserva não acaba"
	var gain: String = "%d por tiro" % roundi(data.shot.damage)
	return SheetItem.make(data.display_name, effect, gain).used_by(&"reload")


## O equipamento vestido. Sem nenhum, diz o que há no armário.
static func gear(agent: AgentCube) -> SheetItem:
	var worn: GearData = GearData.find(agent.skills.gear)
	if worn:
		return SheetItem.make(worn.display_name, worn.effect).pictured(worn.id)
	var owned: PackedStringArray = []
	for other: GearData in GearData.load_all():
		if Session.owns(other.id):
			owned.append(other.display_name)
	var shelf: String = "No armário: " + ", ".join(owned) if owned else "O armário está vazio"
	return SheetItem.make("Sem equipamento", shelf).pictured(GearData.LASER).missing()


static func finisher(agent: AgentCube) -> SheetItem:
	var used: FinisherData = agent.finish.finisher
	var image: StringName = StringName("finish_%s" % used.id)
	return SheetItem.make(used.display_name, used.effect).pictured(image).used_by(&"attack")


## Os itens que duram, com o que falta marcado.
static func kit(agent: AgentCube) -> Array[SheetItem]:
	var found: Array[SheetItem] = []
	for item: ShopItem in KIT:
		var has: bool = agent.skills.boosts.has(item.boost)
		if item.kind == ShopItem.Kind.FAST_RELOAD:
			has = agent.shot.reload_time < 1.0
		var row: SheetItem = SheetItem.make(item.display_name, item.effect_text())
		row.image = item.prop
		row.has = has
		if not has:
			row.gain = "$ %d" % item.price
		found.append(row)
	return found


## Os caminhos deste número.
static func paths(agent: AgentCube) -> Array[SheetItem]:
	return _learned(agent, SkillTree.load_tree().of_number(agent.number()))


## Os atributos do treino.
static func basics(agent: AgentCube) -> Array[SheetItem]:
	return _learned(agent, SkillTree.load_tree().basics())


static func gas(agent: AgentCube) -> SheetItem:
	var state: GasState = agent.gas.state
	var cost: float = state.settings.health_cost * _gas_scale(agent)
	var effect: String = "Cada uso leva %d%% da vida máxima" % roundi(cost * 100.0)
	var uses: String = "%d de %d usos" % [state.uses_left, state.settings.uses_per_mission]
	return SheetItem.make("Gás", effect, uses).used_by(&"gas")


## O poder só é conhecido depois do primeiro uso.
static func power(agent: AgentCube) -> SheetItem:
	var state: GasState = agent.gas.state
	if not state.revealed:
		return SheetItem.make(UNKNOWN, "Ninguém sabe até você inalar").missing()
	var what: String = POWERS.get(state.power.display_name, "")
	var time: String = _seconds(state.power.duration_frames)
	return SheetItem.make(state.power.display_name, what, time).used_by(&"gas")


## A doença que ficou, ou nulo.
static func disease(agent: AgentCube) -> SheetItem:
	var sick: Disease = agent.gas.state.disease
	if sick == null:
		return null
	var effects: PackedStringArray = []
	if sick.speed < 1.0:
		effects.append("Anda %s mais devagar" % _percent(1.0 - sick.speed))
	if sick.aim_spread_deg > 0.0:
		effects.append("O tiro desvia até %d graus" % roundi(sick.aim_spread_deg))
	if sick.damage_taken > 1.0:
		effects.append("Sofre %s mais dano" % _percent(sick.damage_taken - 1.0))
	return SheetItem.make(sick.display_name, ", ".join(effects))


static func body(agent: AgentCube) -> SheetItem:
	var state: GasState = agent.gas.state
	var effect: String = "Todo uso do gás pode deixar %s" % state.body.disease.display_name
	var chance: String = _percent(state.settings.disease_chance)
	return SheetItem.make("Corpo %s" % state.body.display_name, effect, chance)


## As mudanças que o corpo já fez no poder.
static func reactions(agent: AgentCube) -> Array[SheetItem]:
	var found: Array[SheetItem] = []
	for one: GasReaction in agent.gas.state.reactions.slice(0, MAX_REACTIONS):
		found.append(SheetItem.make(one.title, one.effect))
	return found


static func dodge(agent: AgentCube) -> SheetItem:
	var data: DodgeData = (agent.get_node("Dodge") as AgentDodge).data
	var effect: String = "%s sem levar golpe" % _seconds(data.invulnerable_frames)
	var wait: String = "a cada %s" % _seconds(data.frames + data.cooldown_frames)
	return SheetItem.make("Esquiva", effect, wait).used_by(&"dodge")


## O que só este número faz. `squad` nulo na base.
static func ability(agent: AgentCube, squad: Squad = null) -> SheetItem:
	var mind: AgentSkills = agent.skills
	var tool: String = TOOLS.get(agent.number(), role(agent).display_name)
	var what: SheetItem = SheetItem.make(tool, role(agent).effect)
	match agent.number():
		Squad.LEADER:
			what.title = "Formação"
			what.gain = squad.formation().display_name if squad else ""
			return what.used_by(&"ability")
		Squad.MEDIC:
			what.title = "Cura"
			what.gain = "+%d de vida" % roundi(SQUAD.heal_amount + mind.value(&"heal"))
			what.effect += ", a cada %s" % _seconds(roundi(SQUAD.heal_cooldown_frames))
			return what.used_by(&"ability")
	var known: PackedStringArray = []
	var effects: PackedStringArray = []
	var wait: float = SQUAD.radio_wait
	for path: SkillPath in SkillTree.load_tree().of_number(agent.number()):
		if path.effect.begins_with(ON_KEY) and mind.learned.level(path.id) > 0:
			known.append("Granada" if path.id == &"grenade" else path.display_name)
			effects.append(path.effect.trim_prefix(ON_KEY))
			wait = SQUAD.radio_wait if path.id in BIG_WAIT else SQUAD.grenade_wait
	if known.is_empty():
		return what
	var text: String = "; ".join(effects)
	return SheetItem.make(" + ".join(known), text, "a cada %s" % _seconds(roundi(wait))).used_by(
		&"ability"
	)


static func _learned(agent: AgentCube, list: Array[SkillPath]) -> Array[SheetItem]:
	var found: Array[SheetItem] = []
	for path: SkillPath in list:
		var level: int = agent.skills.learned.level(path.id)
		var item: SheetItem = SheetItem.make(path.display_name, path.effect.trim_prefix(ON_KEY))
		item.image = path.id
		item.level = level
		item.levels = path.values.size()
		item.has = level > 0
		# Sem nível, mostra apagado o que o primeiro daria.
		item.gain = path.gain_text(maxi(level, 1))
		if path.effect.begins_with(ON_KEY):
			item.action = &"ability"
		if level > 0:
			item.short = _short(path, level)
		found.append(item)
	return found


## "+16%", "+12" ou, no gás, "−12%".
static func _short(path: SkillPath, level: int) -> String:
	var value: float = path.values[level - 1]
	if path.id == &"tolerance":
		return "−" + _percent(value)
	return "+" + (_percent(value) if value < 1.0 else str(roundi(value)))


## Na missão a equipe já fez a conta; na base ainda não há equipe.
static func _gas_scale(agent: AgentCube) -> float:
	if agent.down_clock:
		return agent.gas.state.cost_scale
	return 1.0 - agent.skills.value(&"tolerance")


static func _percent(part: float) -> String:
	return "%d%%" % roundi(part * 100.0)


static func _seconds(frames: int) -> String:
	var time: float = float(frames) / Engine.physics_ticks_per_second
	return String.num(time, 1).trim_suffix(".0").replace(".", ",") + " s"
