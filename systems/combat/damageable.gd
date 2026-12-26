class_name Damageable
extends Node
## Coloca o dono na lista de alvos de golpe e avisa quando ele apanha ou cai.

signal damaged(attack: AttackData, direction: Vector3, point: Vector3)
## Zerou a vida, mas ainda pode levantar; `died` só vem se alguém o finalizar.
signal downed
signal rose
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
## Ligado enquanto finaliza alguém.
var shielded: bool = false
## Ao zerar a vida, cai em vez de morrer.
var falls: bool = false
## Metros a mais para ser alcançado (corpo maior que o de um agente).
var extra_radius: float = 0.0
## Quanto chama atenção dos inimigos: 0,5 parece estar ao dobro da distância.
var aggro: float = 1.0
## Quanto da atenção sobra com a névoa do gás. A equipe acerta `aggro` em todo quadro; isto, não.
var veil: float = 1.0
## Quantos golpes podem vir ao mesmo tempo.
var max_attackers: int = 2
## Vagas divididas com a equipe inteira; nulo = só o limite deste corpo.
var slots: StrikeSlots
## Desvio de uma reação do gás: recebe (golpe, direção, quem bateu) e diz se ele foi parar em outro
## corpo. Vazio = o golpe é deste.
var ward: Callable
## Para onde o bloqueio de tiros aponta; zero = aberto.
var guard: Vector3 = Vector3.ZERO
## Abertura total do bloqueio, em graus.
var guard_deg: float = 0.0
## Quem deu o último golpe, mutante ou agente; nulo se foi outra coisa.
var last_attacker: Node3D

var _fallen: bool = false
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


## Sem vida e no chão, esperando levantar ou ser finalizado.
func is_fallen() -> bool:
	return _fallen


func can_be_hit() -> bool:
	return is_alive() and not invulnerable and not shielded


## Volta à luta com parte da vida.
func rise(fraction: float) -> void:
	if not _fallen:
		return
	_fallen = false
	health = max_health * fraction
	rose.emit()


## Cai vivo: quem chama guarda a vida e o levanta com `rise`.
func topple() -> void:
	if not is_alive():
		return
	health = 0.0
	_fallen = true
	downed.emit()


## Morre de vez, de pé ou caído.
func finish() -> void:
	if not is_alive() and not _fallen:
		return
	health = 0.0
	_fallen = false
	died.emit()


## Morte certa: não olha proteção nem bloqueio, e quem já estava caído não levanta mais.
func crush(attack: AttackData) -> void:
	if not is_alive() and not _fallen:
		return
	health = 0.0
	_fallen = false
	last_attacker = null
	damaged.emit(attack, Vector3.ZERO, body().global_position)
	died.emit()


## Volta com a vida cheia; com valor, troca também a vida máxima.
func revive(new_max: float = 0.0) -> void:
	_fallen = false
	if new_max > 0.0:
		base_max = new_max
		max_health = new_max
	health = max_health


## Vida máxima como fração da original (custo do gás e antídoto).
func set_max_fraction(fraction: float) -> void:
	max_health = base_max * fraction
	health = minf(health, max_health)


## Pede uma vaga para golpear este alvo. Falso se já há atacantes demais.
func claim_attack(attacker: Node) -> bool:
	if slots:
		return slots.claim(attacker, self)
	if not has_attack_room(attacker):
		return false
	if not _attackers.has(attacker.get_instance_id()):
		_attackers.append(attacker.get_instance_id())
	return true


## Se este atacante conseguiria a vaga agora, sem pegar.
func has_attack_room(attacker: Node) -> bool:
	if slots:
		return slots.has_room(attacker, self)
	_attackers = _attackers.filter(func(id: int) -> bool: return is_instance_id_valid(id))
	return _attackers.has(attacker.get_instance_id()) or _attackers.size() < max_attackers


func release_attack(attacker: Node) -> void:
	if slots:
		slots.release(attacker)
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


## `power` multiplica o dano pelo que o atacante tem de bônus. `by` é quem bateu.
func take_hit(
	attack: AttackData, direction: Vector3, point: Vector3, power: float = 1.0, by: Node3D = null
) -> void:
	if not can_be_hit():
		return
	if attack.is_shot and blocks(direction):
		blocked.emit(direction, point)
		return
	if ward.is_valid() and ward.call(attack, direction, by):
		return
	var amount: float = attack.damage * damage_multiplier * toughness * weakness * cover * power
	if is_exposed():
		amount *= _exposed
	health = maxf(health - amount, 0.0)
	last_attacker = by
	damaged.emit(attack, direction, point)
	if is_alive():
		return
	if falls:
		_fallen = true
		downed.emit()
	else:
		died.emit()
