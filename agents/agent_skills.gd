class_name AgentSkills
extends Node
## Efeitos dos caminhos em um agente: furtividade, bônus de dano, marcação e supressão.

## Quadros sem atirar, golpear nem apanhar até sumir (caminho Furtividade).
const HIDE_FRAMES: int = 120
const HIDDEN_AGGRO: float = 0.2
const HIDDEN_ALPHA: float = 0.65
## Com a ghillie, quadros parado até sumir.
const STILL_FRAMES: int = 60
const SHOCK_FRAMES: int = 60
const LASER_EXPOSE: float = 1.2
const MARK_FRAMES: int = 300
const SLOW_FRAMES: int = 60
## Os mutantes caem em cima de quem está preso.
const HELD_AGGRO: float = 2.5
const FRONT_AGGRO: float = 1.4
const RALLY_COLOR: Color = Color(1.0, 0.9, 0.52, 0.8)

var learned: SkillSet = SkillSet.new()
## Equipamento vestido; vazio = nenhum.
var gear: StringName = &""
## Reforços comprados na missão: somam aos caminhos e acabam com ela, ou com o agente.
var boosts: Dictionary[StringName, float] = {}
## Bônus de dano da formação.
var formation_power: float = 1.0

var _quiet: int = 0
var _hidden: bool = false
var _rally: float = 0.0
var _rally_until: int = 0

@onready var _agent: AgentCube = get_parent() as AgentCube


func _ready() -> void:
	_agent.damageable.damaged.connect(_on_damaged)
	_agent.get_node("Attack").connect("hit_landed", _on_melee)


func value(id: StringName) -> float:
	return learned.value(id) + boosts.get(id, 0.0)


func add_boost(id: StringName, amount: float) -> void:
	boosts[id] = amount
	apply_body()


func is_hidden() -> bool:
	return _hidden


## Vida e corpo de acordo com o que aprendeu. Chamado ao entrar na missão.
func apply_body() -> void:
	var life: Damageable = _agent.damageable
	var part: float = life.health / life.max_health
	life.base_max = _agent.stats.max_health + value(&"front") + value(&"health")
	life.max_health = life.base_max * _agent.gas.state.max_fraction
	life.health = life.max_health * part


## Quanto este agente chama a atenção além do normal.
func aggro_scale() -> float:
	if _agent.bind.is_held():
		return HELD_AGGRO
	if _hidden:
		return HIDDEN_AGGRO
	return FRONT_AGGRO if value(&"front") > 0.0 else 1.0


## Multiplicador do dano que sai deste agente agora.
func power() -> float:
	var total: float = 1.0 + value(&"damage")
	if SimClock.now() < _rally_until:
		total += _rally
	if _hidden:
		total += value(&"stealth")
	return total * formation_power * IdleWatch.DATA.share_of(_agent.driven)


## O 1 anima este agente por um tempo.
func rally(bonus: float, frames: int) -> void:
	_rally = bonus
	_rally_until = SimClock.now() + frames
	GasFx.ring(_agent.get_parent(), _agent.global_position, 1.0, RALLY_COLOR)


## Depois de um tiro. `target` nulo = errou.
func after_shot(target: Damageable) -> void:
	_reveal()
	if target == null or target.team != Damageable.Team.ENEMY:
		return
	var mark: float = 1.0 + value(&"mark")
	if gear == GearData.LASER:
		mark = maxf(mark, LASER_EXPOSE)
	if mark > 1.0:
		target.expose(mark, MARK_FRAMES)
	var enemy: EnemyCube = target.body() as EnemyCube
	if enemy and value(&"pressure") > 0.0:
		enemy.slow(1.0 - value(&"pressure"), SLOW_FRAMES)


func _physics_process(_delta: float) -> void:
	var cloaked: bool = gear == GearData.GHILLIE
	if value(&"stealth") <= 0.0 and not cloaked:
		return
	if _agent.is_down() or _agent.is_attacking() or _agent.gas.is_active():
		_reveal()
		return
	# Só com a ghillie, andar aparece; o caminho do 2 some até andando.
	if value(&"stealth") <= 0.0 and _agent.velocity.length() > 0.5:
		_reveal()
		return
	_quiet += 1
	if _quiet >= (STILL_FRAMES if cloaked else HIDE_FRAMES) and not _hidden:
		_set_hidden(true)


func _reveal() -> void:
	_quiet = 0
	if _hidden:
		_set_hidden(false)


func _set_hidden(on: bool) -> void:
	_hidden = on
	var mesh: MeshInstance3D = _agent.get_node("Body/Mesh")
	mesh.transparency = HIDDEN_ALPHA if on else 0.0


func _on_damaged(_hit: AttackData, _dir: Vector3, _point: Vector3) -> void:
	_reveal()


func _on_melee(target: Damageable) -> void:
	_reveal()
	var heavy: bool = (_agent.get_node("Attack") as AgentAttack).attack.is_heavy()
	if heavy and gear == GearData.SHOCK and target.body() is EnemyCube:
		(target.body() as EnemyCube).stun(SHOCK_FRAMES)
		GasFx.ring(_agent.get_parent(), target.body().global_position, 1.2, SkillActions.TECH)
	if heavy and target.team == Damageable.Team.ENEMY:
		var ability: AgentAbility = _agent.get_node_or_null("Ability")
		if ability:
			ability.rally_squad()
