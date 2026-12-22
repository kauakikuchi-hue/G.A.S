class_name Squad
extends Node3D
## A equipe de cinco: cria os aliados de IA, conta o tempo de quem cai e deixa só o 5
## levantar. Sem ninguém de pé, a missão acabou.

signal wiped

const AGENT: PackedScene = preload("res://agents/agent_cube.tscn")
const LEADER: int = 1
const MEDIC: int = 5
const SIZE: int = 5

@export var data: SquadData
@export var brain: BrainData

var player: AgentCube
var members: Array[AgentCube] = []

var _clocks: Dictionary = {}
var _formation: int = 0
## Para onde o grupo anda: a frente da formação.
var _heading: Vector3 = Vector3.FORWARD


## Monta a equipe em volta do jogador, com os números que faltam.
func assemble(player_agent: AgentCube) -> void:
	player = player_agent
	_enlist(player)
	var slot: int = 0
	for n: int in range(1, SIZE + 1):
		if n == player.number():
			continue
		var ally: AgentCube = AGENT.instantiate()
		ally.is_player = false
		ally.tag = "%d%s" % [n, player.tag.right(1)]
		var around: Vector3 = Vector3.BACK.rotated(Vector3.UP, slot * TAU / 4.0 + 0.4) * 2.2
		ally.position = to_local(player.global_position + around)
		add_child(ally)
		var mind: AgentBrain = AgentBrain.new()
		mind.setup(self, brain, slot)
		mind.name = "Brain"
		ally.add_child(mind)
		_enlist(ally)
		slot += 1


func standing() -> Array[AgentCube]:
	return members.filter(func(a: AgentCube) -> bool: return not a.is_down())


func clock_of(agent: AgentCube) -> DownClock:
	return _clocks[agent] as DownClock


func is_lost(agent: AgentCube) -> bool:
	return clock_of(agent).lost


## Quem não foi salvo a tempo nesta missão.
func casualties() -> int:
	return members.filter(is_lost).size()


## O 5, se estiver de pé.
func medic() -> AgentCube:
	return _standing_number(MEDIC)


func formation() -> FormationData:
	return data.formations[_formation]


func next_formation() -> void:
	set_formation((_formation + 1) % data.formations.size())


func set_formation(index: int) -> void:
	_formation = index


## Lugar deste aliado na formação, em volta de quem o grupo acompanha.
func slot_spot(agent: AgentCube) -> Vector3:
	var anchor: AgentCube = leader_for(agent)
	if anchor == null:
		return agent.global_position
	var index: int = maxi(members.find(agent) - 1, 0)
	var turn: Basis = Basis.looking_at(_heading, Vector3.UP)
	return anchor.global_position + turn * formation().slots[index]


func in_place(agent: AgentCube) -> bool:
	if agent.is_down():
		return false
	return agent.global_position.distance_to(slot_spot(agent)) <= data.hold_distance


## A formação vale com o 1 de pé e gente bastante na posição.
func formation_holds() -> bool:
	if _standing_number(LEADER) == null or player.is_down():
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
	return formation().medic_rate if _has_bonus(agent) else 1.0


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


## Respiro entre ondas: vida para quem está de pé e balas para os aliados.
func rest(health: float) -> void:
	for agent: AgentCube in standing():
		agent.damageable.heal(health)
		if agent != player:
			agent.shot.refill_reserve()


func _physics_process(_delta: float) -> void:
	_update_formation()
	var healer: AgentCube = medic()
	for agent: AgentCube in members:
		match clock_of(agent).tick(_can_revive(healer, agent)):
			DownClock.Event.SAVED:
				agent.get_up(data.revive_health)
				_update_camera()
			DownClock.Event.LOST:
				_bury(agent)


func _enlist(agent: AgentCube) -> void:
	members.append(agent)
	agent.waits_for_medic = true
	if agent != player and agent.number() == MEDIC:
		agent.damageable.aggro = data.medic_aggro
	_clocks[agent] = DownClock.new(data)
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
	if medic() == null:
		for other: AgentCube in members:
			if clock_of(other).down:
				clock_of(other).give_up()
				_bury(other)
	_update_camera()
	if standing().is_empty():
		wiped.emit()


func _bury(agent: AgentCube) -> void:
	(agent.get_node("Marker") as Node3D).visible = false


## Com o jogador no chão, a câmera acompanha quem ainda luta.
func _update_camera() -> void:
	var camera: IsoCamera = player.get_camera()
	if camera == null:
		return
	var watched: AgentCube = player
	if player.is_down():
		var up: Array[AgentCube] = standing()
		if medic():
			watched = medic()
		elif not up.is_empty():
			watched = up[0]
	camera.follow(watched)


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


func _update_formation() -> void:
	var walk: Vector3 = Vector3(player.velocity.x, 0.0, player.velocity.z)
	if walk.length() > 1.0:
		var angle: float = _heading.signed_angle_to(walk, Vector3.UP)
		_heading = _heading.rotated(Vector3.UP, angle * 0.08).normalized()
	for agent: AgentCube in members:
		agent.squad_speed = formation().speed if _has_bonus(agent) else 1.0
	var camera: IsoCamera = player.get_camera()
	if camera:
		var eyes: float = data.sniper_vision if player.number() == 2 else 1.0
		camera.vision = eyes * (formation().vision if _has_bonus(player) else 1.0)
