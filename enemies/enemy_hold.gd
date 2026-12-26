class_name EnemyHold
extends RefCounted
## Em quem um mutante bate por ordem da luta: o aliado que o segura ou o jogador parado.

var ally: AgentCube
## O jogador parado que ele foi buscar; vale mais que quem o segura.
var idle_player: AgentCube
## Chefe ninguém segura.
var allowed: bool = true

## Até quando nenhum aliado o segura: um jogador acabou de bater nele.
var _loose_until: int = 0


func loosen() -> void:
	ally = null
	_loose_until = SimClock.now() + IdleWatch.DATA.loose_frames


## Se este aliado pode segurá-lo: ninguém o segura nem um jogador acabou de bater nele.
func may_take(enemy: EnemyCube, agent: AgentCube) -> bool:
	if not allowed or SimClock.now() < _loose_until:
		return false
	return _keeper(enemy) == null or ally == agent


## Quem ele deve atacar; nulo = o mais perto.
func chosen(enemy: EnemyCube) -> AgentCube:
	if is_instance_valid(idle_player) and not idle_player.is_down():
		return idle_player
	return _keeper(enemy)


## Quem o segura, se ainda está de pé, perto e com a IA.
func _keeper(enemy: EnemyCube) -> AgentCube:
	if is_instance_valid(ally) and not ally.is_down() and not ally.driven:
		if enemy.global_position.distance_to(ally.global_position) <= enemy.stats.sight:
			return ally
	ally = null
	return null
