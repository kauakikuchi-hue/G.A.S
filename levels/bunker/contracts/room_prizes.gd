class_name RoomPrizes
extends RefCounted
## Entrega o que a sala prometeu na porta, na hora em que o último mutante dela cai.

const DATA: PrizeData = preload("res://data/contracts/prizes.tres")
const MONEY_COLOR: Color = Coin.COLOR
const HEAL_RING: float = 1.3
const GAS_RING: float = 1.6
const CHEST: Vector3 = Vector3(0.0, 0.7, 0.0)

var _director: BunkerDirector


func setup(director: BunkerDirector) -> RoomPrizes:
	_director = director
	return self


## `from` é onde o último caiu: de lá sai o prêmio. Cada sala paga uma vez.
func deliver(cell: Vector2i, from: Vector3) -> void:
	var room: FloorRoom = _director.plan.rooms.get(cell)
	if room == null or room.prize == FloorRoom.Prize.NONE:
		return
	var prize: FloorRoom.Prize = room.prize
	room.prize = FloorRoom.Prize.NONE
	label_doors(_director.map)
	match prize:
		FloorRoom.Prize.MONEY:
			_pay(from)
		FloorRoom.Prize.HEAL:
			_heal(from)
		FloorRoom.Prize.GAS:
			_hand_gas(from)


static func money_on(floor_index: int) -> int:
	return DATA.money + DATA.money_per_floor * (floor_index + 1)


## Cada porta anuncia a sala que ainda não pagou: a que ninguém viu e, abertas as duas, a do fundo.
static func label_doors(map: FloorMap) -> void:
	for door: FloorDoor in map.doors:
		door.prize = _prize_behind(map, door.link)


func _pay(from: Vector3) -> void:
	Coin.drop(_director, from, money_on(_director.floor_index), _director.squad.player)
	_director.get_tree().call_group(Coin.GROUP, "rush")
	GasFx.ring(_director, from, HEAL_RING, MONEY_COLOR)


func _heal(from: Vector3) -> void:
	var amount: float = DATA.heal * ContractBoard.risk().heal
	for agent: AgentCube in _director.squad.standing():
		agent.damageable.heal(amount)
		GasFx.bolt(_director, from + CHEST, agent.global_position + CHEST, GasFx.TECH)
		GasFx.ring(_director, agent.global_position, HEAL_RING, GasFx.TECH)
	_director.contract.heal(amount)
	Sfx.once(_director, &"heal", -6.0)


## Quem tem menos leva; no empate, quem o jogador controla.
func _hand_gas(from: Vector3) -> void:
	var poorest: AgentCube = null
	var order: Array[AgentCube] = _director.squad.standing()
	if order.has(_director.squad.player):
		order.erase(_director.squad.player)
		order.push_front(_director.squad.player)
	for agent: AgentCube in order:
		if poorest == null or agent.gas.state.uses_left < poorest.gas.state.uses_left:
			poorest = agent
	if poorest == null:
		return
	poorest.gas.state.gain_use()
	GasFx.bolt(_director, from + CHEST, poorest.global_position + CHEST)
	show_gas(_director, poorest)


static func show_gas(on: Node, agent: AgentCube) -> void:
	GasFx.implosion(on, agent.global_position, GAS_RING)
	Sfx.once(on, &"gas", -10.0)


static func _prize_behind(map: FloorMap, link: FloorLink) -> FloorRoom.Prize:
	var near: FloorRoom = map.plan.rooms[link.from]
	var far: FloorRoom = map.plan.rooms[link.to]
	if map.is_open(link.from) != map.is_open(link.to):
		# Do lado errado o atalho não é um caminho a escolher.
		if link.kind == FloorLink.Kind.SHORTCUT and map.is_open(link.from):
			return FloorRoom.Prize.NONE
		return near.prize if map.is_open(link.to) else far.prize
	return far.prize if far.prize != FloorRoom.Prize.NONE else near.prize
