class_name Squad
extends Node3D
## A equipe de cinco: cria os aliados de IA, conta o tempo de quem cai e deixa só o 5
## levantar. Sem ninguém de pé, a missão acabou.

signal wiped
## O jogador passou a controlar outro agente.
signal control_changed(agent: AgentCube)
## Esta tela passou a mostrar outro agente (no online, cada máquina tem o seu).
signal view_changed(agent: AgentCube)

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const LEADER: int = 1
const MEDIC: int = 5
const SIZE: int = 5

@export var data: SquadData
@export var brain: BrainData

var player: AgentCube
var members: Array[AgentCube] = []
var control: SquadControl = SquadControl.new()
var orders: SquadOrders = SquadOrders.new()
var party: SquadParty = SquadParty.new()
var hands: SquadHands = SquadHands.new()
var marks: QuickMarks = QuickMarks.new()
var undertaker: Undertaker = Undertaker.new()

## Onde o módulo de equipe precisa de cada número; a IA dele vai até lá.
var duties: Dictionary[int, Vector3] = {}
## Perigo marcado no chão (x, z) e o raio dele; a IA sai de dentro. Raio 0 = nenhum.
var hazard: Vector3 = Vector3.ZERO
var hazard_radius: float = 0.0
## O jogador escolheu a formação; a IA do 1 não troca mais nesta missão.
var formation_chosen: bool = false
## Quantos recrutas o 3 já mandou buscar nesta missão.
var reinforcements: int = 0
## Quedas da equipe na missão, salvas ou não.
var falls: int = 0
## Quantos mutantes golpeiam a equipe ao mesmo tempo.
var strikes: StrikeSlots = StrikeSlots.new()

var _clocks: Dictionary = {}
var _formation: int = 0
## Lugares da formação: quem sai do controle fica com o lugar de quem entrou.
var _slots: Array[AgentCube] = []
## Quem o jogador controlou nesta onda (gasta as próprias balas).
var _driven: Array[AgentCube] = []
## Para onde o grupo anda: a frente da formação.
var _heading: Vector3 = Vector3.FORWARD
## O mutante que foi buscar o jogador parado.
var _hunter: EnemyCube
var _fighting: bool = false


## Monta a equipe em volta do jogador, com os números que faltam.
func assemble(player_agent: AgentCube) -> void:
	party.setup(self)
	hands.setup(self)
	marks.setup(self)
	player = player_agent
	_driven = [player]
	_enlist(player, Squad.SIZE)
	var slot: int = 0
	for n: int in range(1, SIZE + 1):
		if n == player.number():
			continue
		var ally: AgentCube = AGENT.instantiate()
		ally.is_player = false
		ally.tag = "%d%s" % [n, player.tag.right(1)]
		var around: Vector3 = Vector3.BACK.rotated(Vector3.UP, slot * TAU / 4.0 + 0.4) * 2.2
		ally.wallet = player.wallet
		ally.position = to_local(player.global_position + around)
		add_child(ally)
		Session.restore_member(ally)
		_enlist(ally, slot)
		_slots.append(ally)
		slot += 1
	# Colega não tranca a passagem: um atravessa o outro, e a IA só se afasta aos poucos.
	for agent: AgentCube in members:
		for other: AgentCube in members:
			if other != agent:
				agent.add_collision_exception_with(other)
	control.setup(self)
	add_child(control)
	orders.setup(self)
	add_child(orders)
	add_child(party)
	add_child(hands)
	add_child(marks)
	add_child(undertaker.setup(self))


## Chamado por SquadControl: `agent` vira o centro do grupo.
func change_player(agent: AgentCube) -> void:
	var old: AgentCube = player
	player = agent
	_slots[_slots.find(agent)] = old
	if agent not in _driven:
		_driven.append(agent)
	_set_aggro(old)
	_set_aggro(agent)
	control_changed.emit(agent)
	view_changed.emit(party.viewed())


## Força de um caminho na equipe: só vale com o número dono dele de pé.
func skill(number: int, id: StringName) -> float:
	var agent: AgentCube = _standing_number(number)
	return agent.skills.value(id) if agent else 0.0


## A habilidade do 1; nula se ele está no chão.
func leader_ability() -> AgentAbility:
	var leader: AgentCube = _standing_number(LEADER)
	return leader.get_node("Ability") as AgentAbility if leader else null


func standing() -> Array[AgentCube]:
	return members.filter(func(a: AgentCube) -> bool: return not a.is_down())


func clock_of(agent: AgentCube) -> DownClock:
	return _clocks[agent] as DownClock


func is_lost(agent: AgentCube) -> bool:
	return clock_of(agent).lost


## Quem não foi salvo a tempo nesta missão.
func casualties() -> int:
	return members.filter(is_lost).size() + reinforcements


## O 5, se estiver de pé.
func medic() -> AgentCube:
	return _standing_number(MEDIC)


func formation() -> FormationData:
	return data.formations[_formation]


func next_formation() -> void:
	var letter: String = player.tag.right(1)
	for step: int in range(1, data.formations.size() + 1):
		var index: int = (_formation + step) % data.formations.size()
		if data.formations[index].is_unlocked(letter):
			set_formation(index)
			return


func set_formation(index: int) -> void:
	_formation = index


## Lugar deste aliado na formação, em volta de quem o grupo acompanha.
func slot_spot(agent: AgentCube) -> Vector3:
	var anchor: AgentCube = leader_for(agent)
	if anchor == null:
		return agent.global_position
	var center: Vector3 = anchor.global_position
	if orders.kind == SquadOrders.Kind.DEFEND:
		center = orders.point
	var offset: Vector3 = formation().slots[maxi(_slots.find(agent), 0)]
	if orders.kind == SquadOrders.Kind.RETREAT:
		offset *= data.retreat_scale
	var spot: Vector3 = center + Basis.looking_at(_heading, Vector3.UP) * offset
	return PathGrid.current.free_spot(center, spot) if PathGrid.current else spot


func in_place(agent: AgentCube) -> bool:
	if agent.is_down():
		return false
	return agent.global_position.distance_to(slot_spot(agent)) <= data.hold_distance


## A formação vale com o 1 de pé e gente bastante na posição.
func formation_holds() -> bool:
	if leader_ability() == null or player.is_down():
		return false
	var count: int = 0
	for agent: AgentCube in members:
		if agent != player and in_place(agent):
			count += 1
	return count >= data.hold_count


## Vida média de quem está de pé, de 0 a 1.
func average_health() -> float:
	var total: float = 0.0
	var up: Array[AgentCube] = standing()
	for agent: AgentCube in up:
		total += agent.damageable.health / agent.damageable.max_health
	return total / up.size() if not up.is_empty() else 0.0


## Ritmo da espera da cura.
func medic_rate(agent: AgentCube) -> float:
	return _boost(formation().medic_rate) if _has_bonus(agent) else 1.0


func nearest_down(from: Vector3) -> AgentCube:
	var best: AgentCube = null
	for agent: AgentCube in members:
		if not clock_of(agent).down:
			continue
		if best == null or _closer(from, agent, best):
			best = agent
	return best


## Quem o aliado acompanha: o jogador; sem ele, o primeiro de pé.
func leader_for(agent: AgentCube) -> AgentCube:
	if not player.is_down():
		return player
	for other: AgentCube in standing():
		if other != agent:
			return other
	return null


## Respiro entre ondas: vida para quem está de pé e balas para quem só a IA controlou.
func rest(health: float) -> void:
	for agent: AgentCube in standing():
		agent.damageable.heal(health)
		if agent not in _driven and not party.is_driven(agent):
			agent.shot.refill_reserve()
	_driven = [player]


func _physics_process(_delta: float) -> void:
	if SimClock.now() % 10 == 0:
		_fighting = _in_combat()
	_update_formation()
	_watch_idle()
	var healer: AgentCube = medic()
	var quick: float = skill(MEDIC, &"revive")
	var cheaper: float = 1.0 - skill(MEDIC, &"chem")
	for agent: AgentCube in members:
		agent.gas.state.cost_scale = cheaper * (1.0 - agent.skills.value(&"tolerance"))
		_set_aggro(agent)
		agent.in_fight = _fighting
		var reviving: bool = _can_revive(healer, agent)
		if reviving and clock_of(agent).down:
			healer.last_aid_frame = SimClock.now()
			healer.idle.act()
		match clock_of(agent).tick(reviving, 1.0 / (1.0 - quick), 1.0 + quick):
			DownClock.Event.SAVED:
				agent.get_up(data.revive_health + quick * 0.7)
				if agent.gas.state.flush():
					MutantCloud.leave(agent.get_parent(), agent.global_position)
			DownClock.Event.LOST:
				_bury(agent)


func _enlist(agent: AgentCube, think_order: int) -> void:
	members.append(agent)
	agent.damageable.slots = strikes
	agent.waits_for_medic = true
	agent.skills.apply_body()
	_set_aggro(agent)
	var mind: AgentBrain = AgentBrain.new()
	mind.setup(self, brain, think_order)
	mind.name = "Brain"
	agent.add_child(mind)
	_clocks[agent] = DownClock.new(data)
	agent.down_clock = _clocks[agent]
	agent.finished_off.connect(_on_finished_off.bind(agent))
	agent.damageable.died.connect(_on_fell.bind(agent))
	var ability: AgentAbility = AgentAbility.new()
	ability.setup(self)
	agent.add_child(ability)
	var mark: DownMarker = DownMarker.new()
	mark.clock = _clocks[agent]
	agent.add_child(mark)


func _can_revive(healer: AgentCube, fallen: AgentCube) -> bool:
	if healer == null or healer.is_busy() or healer.shot.is_aiming():
		return false
	return healer.global_position.distance_to(fallen.global_position) <= data.revive_radius


## Sem o 5 de pé, ninguém mais pode ser levantado: quem está no chão fica.
func _on_fell(agent: AgentCube) -> void:
	clock_of(agent).fall()
	falls += 1
	undertaker.catch(agent)
	if medic() == null and not undertaker.holds_medic():
		for other: AgentCube in members:
			if clock_of(other).down and other != undertaker.held:
				clock_of(other).give_up()
				_bury(other)
	if standing().is_empty() and undertaker.held == null:
		wiped.emit()


func _on_finished_off(agent: AgentCube) -> void:
	if clock_of(agent).down and agent != undertaker.held:
		clock_of(agent).give_up()
		_bury(agent)


func _bury(agent: AgentCube) -> void:
	(agent.get_node("Marker") as Node3D).visible = false


## Quem o jogador controla chama mais atenção dos inimigos.
func _set_aggro(agent: AgentCube) -> void:
	agent.driven = party.is_driven(agent)
	if party.is_driven(agent):
		agent.damageable.aggro = IdleWatch.DATA.idle_aggro if agent.idle.is_idle() else 1.0
	elif agent.number() == MEDIC:
		agent.damageable.aggro = data.medic_aggro
	else:
		agent.damageable.aggro = agent.stats.ally_aggro
	agent.damageable.aggro *= agent.skills.aggro_scale()


## Jogador parado numa luta: uma vaga de ataque fica para ele e o mutante mais perto vem.
func _watch_idle() -> void:
	var lazy: AgentCube = null
	for agent: AgentCube in party.people():
		agent.idle.tick(_nearest_awake(agent) != null)
		if lazy == null and agent.idle.is_idle():
			lazy = agent
	strikes.reserved = lazy.damageable if lazy else null
	var next: EnemyCube = _nearest_awake(lazy) if lazy else null
	if next != _hunter and is_instance_valid(_hunter):
		if lazy and _hunter.hold.idle_player == lazy and _hunter.is_alive():
			return
		_hunter.hold.idle_player = null
	_hunter = next
	if _hunter:
		_hunter.hold.idle_player = lazy


func _nearest_awake(agent: AgentCube) -> EnemyCube:
	var best: EnemyCube = null
	var best_dist: float = IdleWatch.DATA.idle_range
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or enemy.asleep or not enemy.is_alive():
			continue
		var dist: float = agent.global_position.distance_to(enemy.global_position)
		if dist <= best_dist:
			best = enemy
			best_dist = dist
	return best


func _closer(from: Vector3, a: AgentCube, b: AgentCube) -> bool:
	return from.distance_to(a.global_position) < from.distance_to(b.global_position)


func _standing_number(number: int) -> AgentCube:
	for agent: AgentCube in standing():
		if agent.number() == number:
			return agent
	return null


## O jogador é o centro do grupo, então basta a formação valer.
func _has_bonus(agent: AgentCube) -> bool:
	return formation_holds() and (agent == player or in_place(agent))


## Caminho Formação do 1: aumenta o que a formação dá.
func _boost(bonus: float) -> float:
	return 1.0 + (bonus - 1.0) * (1.0 + skill(LEADER, &"formation"))


func _update_formation() -> void:
	var walk: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	if walk.length() > 1.0:
		var angle: float = _heading.signed_angle_to(walk, Vector3.UP)
		# Em combate o grupo gira devagar: o jogador anda para todo lado e eles não.
		var turn: float = 0.015 if _fighting else 0.08
		_heading = _heading.rotated(Vector3.UP, angle * turn).normalized()
	for agent: AgentCube in members:
		var bonus: bool = _has_bonus(agent)
		agent.squad_speed = _boost(formation().speed) if bonus else 1.0
		agent.skills.formation_power = _boost(formation().power) if bonus else 1.0
		agent.damageable.cover = formation().guard if bonus else 1.0
		agent.damageable.notice = formation().notice if bonus else 1.0
	var camera: IsoCamera = player.get_camera()
	if camera:
		var eyes: float = data.sniper_vision if player.number() == 2 else 1.0
		camera.vision = eyes * (_boost(formation().vision) if _has_bonus(player) else 1.0)
		camera.vision *= 1.0 + skill(3, &"recon")


func _in_combat() -> bool:
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var body: Damageable = node as Damageable
		if body and body.team == Damageable.Team.ENEMY and body.is_alive():
			var enemy: EnemyCube = body.get_parent() as EnemyCube
			if enemy and not enemy.asleep:
				return true
	return false
