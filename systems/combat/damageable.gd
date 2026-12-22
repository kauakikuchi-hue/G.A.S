class_name Damageable
extends Node
## Coloca o dono na lista de alvos de golpe e avisa quando ele apanha ou cai.

signal damaged(attack: AttackData, direction: Vector3, point: Vector3)
signal died
## Um tiro parou no bloqueio e não feriu.
signal blocked(direction: Vector3, point: Vector3)

enum Team { AGENT, ENEMY }

const GROUP: StringName = &"damageable"

@export var max_health: float = 100.0
@export var team: Team = Team.ENEMY

var health: float = 0.0
## Vida máxima sem as perdas do gás.
var base_max: float = 0.0
## Fração do dano que entra (poder do gás).
var damage_multiplier: float = 1.0
## Fração do dano que o grau da missão deixa passar.
var toughness: float = 1.0
## Quanto a mais o corpo sofre (doença do gás).
var weakness: float = 1.0
## Fração do dano que a formação deixa passar.
var cover: float = 1.0
## De quanto da distância normal um inimigo parado nota este corpo.
var notice: float = 1.0
## Escondido: a mira automática e os aliados não o escolhem.
var hidden: bool = false
## Ligado durante a esquiva.
var invulnerable: bool = false
## Metros a mais para ser alcançado (corpo maior que o de um agente).
var extra_radius: float = 0.0
## Quanto chama atenção dos inimigos: 0,5 parece estar ao dobro da distância.
var aggro: float = 1.0
## Quantos golpes comuns, sem marca no chão, podem vir ao mesmo tempo.
var max_attackers: int = 2
## Para onde o bloqueio de tiros aponta; zero = aberto.
var guard: Vector3 = Vector3.ZERO
## Abertura total do bloqueio, em graus.
var guard_deg: float = 0.0

var _attackers: Array[int] = []
var _exposed: float = 1.0
var _exposed_until: int = 0


func _ready() -> void:
	base_max = max_health
	health = max_health
	add_to_group(GROUP)


## Corpo que o golpe procura (o pai deste nó).
func body() -> Node3D:
	return get_parent() as Node3D


func is_alive() -> bool:
	return health > 0.0


func can_be_hit() -> bool:
	return is_alive() and not invulnerable


## Volta com a vida cheia; com valor, troca também a vida máxima.
func revive(new_max: float = 0.0) -> void:
	if new_max > 0.0:
		base_max = new_max
		max_health = new_max
	health = max_health


## Vida máxima como fração da original (custo do gás e antídoto).
func set_max_fraction(fraction: float) -> void:
	max_health = base_max * fraction
	health = minf(health, max_health)


## Pede uma vaga para um golpe comum neste alvo. Falso se já há atacantes demais.
func claim_attack(attacker: Node) -> bool:
	_attackers = _attackers.filter(func(id: int) -> bool: return is_instance_id_valid(id))
	var id: int = attacker.get_instance_id()
	if _attackers.has(id):
		return true
	if _attackers.size() >= max_attackers:
		return false
	_attackers.append(id)
	return true


func release_attack(attacker: Node) -> void:
	_attackers.erase(attacker.get_instance_id())


## Recupera vida sem passar do máximo; não levanta quem caiu.
func heal(amount: float) -> void:
	if is_alive():
		health = minf(health + amount, max_health)


## Se o bloqueio para um tiro que voa nessa direção.
func blocks(direction: Vector3) -> bool:
	if guard == Vector3.ZERO:
		return false
	return (-direction).angle_to(guard) <= deg_to_rad(guard_deg * 0.5)


## Marcado: sofre mais dano de todos por um tempo.
func expose(multiplier: float, frames: int) -> void:
	_exposed = multiplier
	_exposed_until = SimClock.now() + frames


func is_exposed() -> bool:
	return SimClock.now() < _exposed_until


## `power` multiplica o dano pelo que o atacante tem de bônus.
func take_hit(attack: AttackData, direction: Vector3, point: Vector3, power: float = 1.0) -> void:
	if not can_be_hit():
		return
	if attack.is_shot and blocks(direction):
		blocked.emit(direction, point)
		return
	var amount: float = attack.damage * damage_multiplier * toughness * weakness * cover * power
	if is_exposed():
		amount *= _exposed
	health = maxf(health - amount, 0.0)
	damaged.emit(attack, direction, point)
	if not is_alive():
		died.emit()
