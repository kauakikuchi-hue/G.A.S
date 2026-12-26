class_name GasReaction
extends Resource
## Reação do corpo ao gás: não troca o poder, muda o que ele faz. Fica até o agente morrer.
## Cada uso roda numa cópia, como o poder, então a reação pode guardar estado próprio. Cada uma
## responde só aos momentos que lhe interessam.

const FOLDER: String = "res://data/reactions/"
const IDS: Array[StringName] = [
	&"burp",
	&"contagion",
	&"craving",
	&"chain",
	&"rod",
	&"pile",
	&"human_shield",
	&"transfusion",
	&"gluttony",
	&"decoy",
	&"stab",
	&"echo",
	&"rebound",
	&"thorns",
	&"tackle",
	&"fuse",
	&"slip",
	&"reap",
	&"behind_you",
]
const CHEST: Vector3 = Vector3(0.0, 0.7, 0.0)

@export var id: StringName = &""
@export var title: String = ""
## O que muda, em até três linhas de ficha.
@export var effect: String = ""
## O poder a que pertence; nulo = serve para qualquer um.
@export var power: GasPower


## Nulo se não existe reação com este nome.
static func by_id(wanted: StringName) -> GasReaction:
	return load("%s%s.tres" % [FOLDER, wanted]) as GasReaction if wanted in IDS else null


static func all() -> Array[GasReaction]:
	var found: Array[GasReaction] = []
	for one: StringName in IDS:
		found.append(by_id(one))
	return found


## Se muda este poder. Compara pelo arquivo: o poder em uso é uma cópia.
func suits(other: GasPower) -> bool:
	return power == null or (other != null and power.resource_path == other.resource_path)


## O próprio agente inalou `source`. Não vale para o gás que veio de outro.
func inhaled(_agent: AgentCube, _source: GasPower) -> void:
	pass


func began(_agent: AgentCube) -> void:
	pass


func tick(_agent: AgentCube, _frame: int) -> void:
	pass


## O poder acabou. `cut` = foi cortado, porque o agente caiu.
func ended(_agent: AgentCube, _cut: bool) -> void:
	pass


## O poder feriu alguém.
func struck(_agent: AgentCube, _target: Damageable) -> void:
	pass


## O Pulso soltou uma onda.
func waved(_agent: AgentCube, _center: Vector3) -> void:
	pass


## A Sangria devolveu `amount` de vida, e `spare` não coube no corpo.
func healed(_agent: AgentCube, _amount: float, _spare: float) -> void:
	pass


## O Rastro deixou uma mancha.
func laid(_agent: AgentCube, _patch: GasPatch) -> void:
	pass


## O agente apanhou com o poder ativo.
func hurt(_agent: AgentCube, _attack: AttackData, _by: Node3D) -> void:
	pass


## Verdadeiro se o golpe foi parar em outro corpo e o agente não apanha.
func swallows(_agent: AgentCube, _attack: AttackData, _direction: Vector3, _by: Node3D) -> bool:
	return false


## O agente acertou alguém com a arma; `melee` = de perto.
func landed(_agent: AgentCube, _target: Damageable, _melee: bool) -> void:
	pass


func dodge_began(_agent: AgentCube) -> void:
	pass


func dodging(_agent: AgentCube) -> void:
	pass


func dodge_ended(_agent: AgentCube) -> void:
	pass


## Derruba: mutante cai vivo e levanta com a vida que tinha (o que não cambaleia só atordoa);
## agente fica no chão um instante.
static func knock_down(target: Damageable, way: Vector3, frames: int) -> void:
	var enemy: EnemyCube = target.body() as EnemyCube
	var agent: AgentCube = target.body() as AgentCube
	if enemy:
		_topple(enemy, way, frames)
	elif agent and not agent.is_down():
		agent.bind.daze(mini(frames, AgentBind.DAZE_LIMIT))


static func _topple(enemy: EnemyCube, way: Vector3, frames: int) -> void:
	if not enemy.is_alive():
		return
	enemy.wake()
	if not enemy.stats.staggerable:
		enemy.stun(frames)
		return
	enemy.pushed = Vector3(way.x, 0.0, way.z).normalized()
	var part: float = enemy.life.health / enemy.life.max_health
	enemy.life.topple()
	enemy.fall.start(frames, part)


## Do agente até o alvo, no chão.
static func way_to(agent: AgentCube, target: Damageable) -> Vector3:
	var way: Vector3 = target.body().global_position - agent.global_position
	way.y = 0.0
	return way.normalized() if way.length() > 0.05 else agent.facing()


## Os colegas de pé até esta distância, do mais perto ao mais longe.
static func mates_near(agent: AgentCube, radius: float) -> Array[AgentCube]:
	var found: Array[AgentCube] = []
	var here: Vector3 = agent.global_position
	for node: Node in agent.get_tree().get_nodes_in_group(Damageable.GROUP):
		var mate: AgentCube = node.get_parent() as AgentCube
		if mate == null or mate == agent or mate.is_down():
			continue
		if mate.global_position.distance_to(here) <= radius:
			found.append(mate)
	found.sort_custom(
		func(a: AgentCube, b: AgentCube) -> bool:
			return (
				a.global_position.distance_squared_to(here)
				< b.global_position.distance_squared_to(here)
			)
	)
	return found
