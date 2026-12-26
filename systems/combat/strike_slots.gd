class_name StrikeSlots
extends RefCounted
## Quantos mutantes podem golpear a equipe inteira ao mesmo tempo. Chefe não pede vaga.

var limit: int = 3
## Uma vaga fica guardada para quem atacar este alvo; nulo = nenhuma.
var reserved: Damageable

## Atacante -> alvo, pelos números de instância.
var _taken: Dictionary[int, int] = {}


func claim(attacker: Node, target: Damageable) -> bool:
	if not has_room(attacker, target):
		return false
	_taken[attacker.get_instance_id()] = target.get_instance_id()
	return true


## Se este atacante conseguiria a vaga agora, sem pegar.
func has_room(attacker: Node, target: Damageable) -> bool:
	_drop_gone()
	if _taken.has(attacker.get_instance_id()):
		return true
	var free: int = limit - _taken.size()
	if is_instance_valid(reserved) and reserved != target and not _is_struck(reserved):
		free -= 1
	return free > 0


func release(attacker: Node) -> void:
	_taken.erase(attacker.get_instance_id())


func count() -> int:
	_drop_gone()
	return _taken.size()


func _is_struck(target: Damageable) -> bool:
	return _taken.values().has(target.get_instance_id())


func _drop_gone() -> void:
	for id: int in _taken.keys():
		if not is_instance_id_valid(id):
			_taken.erase(id)
