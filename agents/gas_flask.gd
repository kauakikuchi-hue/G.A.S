class_name GasFlask
extends Grenade
## Frasco do 5 (caminho Química): quebra no chão e deixa uma mancha de gás. Fere quem pisa,
## inclusive aliados, menos quem jogou. Não muda os mutantes.

const SPILL: AttackData = preload("res://data/attack_flask.tres")
const PATCH_FRAMES: int = 240
## Quadros entre um dano e outro para quem fica em cima.
const BITE_FRAMES: int = 30

var _owner_agent: AgentCube


static func toss(agent: AgentCube, spot: Vector3, damage: float) -> void:
	var flask: GasFlask = GasFlask.new()
	flask._owner_agent = agent
	flask._tint = GasFx.COLOR
	flask._reach = SPILL.reach
	flask._launch(agent, spot, SPILL, damage)


func _explode() -> void:
	queue_free()
	if not is_instance_valid(_owner_agent):
		return
	Sfx.once(get_parent(), &"gas", -6.0)
	GasFx.ring(get_parent(), _to, _reach)
	var patch: GasPatch = GasPatch.new()
	patch.setup(_owner_agent, _attack, PATCH_FRAMES, BITE_FRAMES)
	get_parent().add_child(patch)
	patch.global_position = _to
