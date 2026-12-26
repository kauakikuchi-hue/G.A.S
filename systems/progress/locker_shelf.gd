class_name LockerShelf
extends RefCounted
## O armário: virar outro número da equipe e vestir o equipamento que ela já tem.

const NUMBERS: int = 5


static func numbers(agent: AgentCube) -> Array[ShopRow]:
	var found: Array[ShopRow] = []
	for number: int in range(1, NUMBERS + 1):
		var role: RoleData = RoleData.of_number(number)
		var here: bool = agent.number() == number
		var points: int = Session.points_of(number)
		var state: String = SkillShelf.amount(points, "ponto") if points > 0 else ""
		var row: ShopRow = ShopRow.make(
			"%d  %s" % [number, role.display_name],
			role.effect,
			"você" if here else state,
			not here,
			true
		)
		row.is_owned = here
		row.image = role.image
		row.verb = "VIRAR O %d" % number
		found.append(row)
	return found


## Guarda o número de agora e assume o deste cartão, com o gás e as melhorias dele.
static func become(agent: AgentCube, index: int) -> bool:
	var number: int = index + 1
	if number < 1 or number > NUMBERS or agent.number() == number:
		return false
	Session.swap_number(agent, number)
	return true


static func gears(agent: AgentCube) -> Array[ShopRow]:
	var found: Array[ShopRow] = []
	for gear: GearData in GearData.load_all():
		var worn: bool = agent.skills.gear == gear.id
		var owned: bool = Session.owns(gear.id)
		var state: String = "vestido" if worn else "vestir" if owned else "não tem"
		var row: ShopRow = ShopRow.make(
			gear.display_name, gear.effect, state, owned and not worn, true
		)
		row.is_owned = worn
		row.image = gear.id
		row.verb = "VESTIR"
		found.append(row)
	return found


## Veste sem pagar: só o que já é da equipe.
static func wear(agent: AgentCube, index: int) -> bool:
	var gear: GearData = GearData.load_all()[index]
	if not Session.owns(gear.id) or agent.skills.gear == gear.id:
		return false
	return Session.wear(agent, gear)
