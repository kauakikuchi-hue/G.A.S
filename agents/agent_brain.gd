class_name AgentBrain
extends Node
## Decide pelo aliado de IA: foge de golpe, levanta caído (o 5), mantém distância, atira
## sem ninguém da equipe na linha e acompanha o jogador.

const THINK_FRAMES: int = 12
const PERSONAL_SPACE: float = 1.3
## Folga em volta do perigo marcado no chão.
const HAZARD_EDGE: float = 0.7
## Quanto do caminho tem que ser para o lado para seguir por ele na beirada do perigo.
const RING_SLIDE: float = 0.3
## Meia largura do corpo, com folga, para ver se um caminho está livre.
const BODY: float = 0.45
## Quanto o mutante já segurado parece mais perto, e quanto pesa um escudo virado para cá.
const HOLD_GRIP: float = 0.6
const BLOCKED_COST: float = 6.0
## Até onde o robô das simulações vai atrás de um caído.
const FINISH_RANGE: float = 9.0

var data: BrainData
## Joga também pelo agente do jogador (simulação de missão).
var plays_for_player: bool = false
## Para onde ir quando joga pelo jogador e não há luta (simulação).
var errand: Vector3 = Vector3.INF

var _squad: Squad
var _target: Damageable
## O mutante que este aliado segura.
var _held: EnemyCube
var _think: int = 0
var _pause: int = 0
var _formation_wait: int = 0
var _burst: int = 0
var _error: float = 0.0
## Pisou no perigo e ainda está saindo dele.
var _leaving: bool = false
## Lado por onde contorna o perigo; 0 = ainda não escolheu.
var _ring_side: float = 0.0
var _strafe: float = 1.0
var _threat: EnemyCube
var _will_dodge: bool = false
var _busy_reviving: bool = false
## Voltando para o lugar na formação.
var _returning: bool = false
var _steer: WallSteer = WallSteer.new()

@onready var _agent: AgentCube = get_parent() as AgentCube
@onready var _aim: AgentAim = $"../Aim"
@onready var _dodge: AgentDodge = $"../Dodge"
@onready var _attack: AgentAttack = $"../Attack"


func setup(squad: Squad, brain_data: BrainData, slot_index: int) -> void:
	_squad = squad
	data = brain_data
	_think = slot_index * 3
	_strafe = 1.0 if slot_index % 2 == 0 else -1.0
	# Decide antes de o corpo e a arma andarem neste quadro.
	process_physics_priority = -1


func _physics_process(_delta: float) -> void:
	if _is_controlled() and not plays_for_player:
		return
	_agent.move_intent = Vector3.ZERO
	if _agent.is_down() or _agent.finish.is_active():
		return
	_think -= 1
	if _think <= 0:
		_think = THINK_FRAMES
		_target = _choose_target()
	if not is_instance_valid(_target) or not _target.is_alive():
		_target = null
	_steer.danger = _squad.hazard
	_steer.danger_radius = (
		_squad.hazard_radius + HAZARD_EDGE if _squad.hazard_radius > 0.0 else 0.0
	)
	if not _agent.on_radio:
		_use_ability()
	var left: int = _find_threat()
	var goal: Vector3 = _escape(left) if left >= 0 else _travel()
	goal = _around_hazard(goal)
	# Quem foi chamado para uma base entra nela mesmo com a equipe em volta.
	if left >= 0 or _is_controlled() or not _squad.duties.has(_agent.number()):
		goal += _spread_out()
	_agent.move_intent = goal.limit_length(1.0)
	_shoot(left >= 0 or _agent.on_radio)


## Dentro do perigo marcado no chão, sai dele; na beirada, contorna em vez de atravessar.
func _around_hazard(goal: Vector3) -> Vector3:
	var out: Vector3 = _agent.global_position - _squad.hazard
	out.y = 0.0
	var away: float = out.length()
	if _squad.hazard_radius <= 0.0 or away > _squad.hazard_radius + HAZARD_EDGE:
		_leaving = false
		if away > _squad.hazard_radius + HAZARD_EDGE * 2.0:
			_ring_side = 0.0
		return goal
	out = out / away if away > 0.05 else Vector3.RIGHT
	# Quem entrou só volta ao que fazia depois de sair por inteiro: senão, na divisa, a fuga e o
	# caminho se revezam e ninguém sai do lugar.
	_leaving = _leaving or away <= _squad.hazard_radius + 0.2
	if _leaving:
		return _steer.leave(_agent, BODY)
	var tangent: Vector3 = out.cross(Vector3.UP)
	var inward: float = goal.dot(out)
	if inward >= 0.0:
		return goal
	# O caminho já desvia do perigo: basta tirar dele o que entraria. Dar a volta por conta própria
	# levava para o lado errado e prendia no móvel.
	var along: Vector3 = goal - out * inward
	if along.length() > goal.length() * RING_SLIDE:
		return along.normalized() * goal.length()
	# Quem só queria entrar contorna, por um lado só: trocar no meio faz ir e voltar.
	if _ring_side == 0.0:
		_ring_side = 1.0 if goal.dot(tangent) >= 0.0 else -1.0
	elif _agent.is_on_wall() and SimClock.now() % 40 == 0:
		_ring_side = -_ring_side
	return tangent * _ring_side * goal.length()


func _is_controlled() -> bool:
	return _squad.player == _agent or _agent.is_player


## O alvo da ordem primeiro; depois, quem finaliza um colega; preso, quem o prendeu. Sem
## nada disso, segura um mutante só dele; sobrando, ajuda no mais perto do jogador.
func _choose_target() -> Damageable:
	var marked: Damageable = _squad.orders.target
	if marked and is_instance_valid(marked) and marked.is_alive():
		_hold(null)
		return marked
	var killer: EnemyCube = Execution.killer_of(_squad.members)
	if killer and killer.is_alive() and _aim.can_see(killer):
		return killer.life
	var captor: EnemyCube = _agent.bind.captor()
	if captor and _aim.can_see(captor):
		return captor.get_node("Damageable") as Damageable
	if not _agent.driven:
		_hold(_pick_to_hold())
		return _held.life if _held else _nearest_to_player()
	if is_instance_valid(_target) and _target.is_alive() and _aim.can_see(_target.body()):
		if not _target.blocks(_target.body().global_position - _agent.global_position):
			return _target
	var body: Node3D = _aim.find_target()
	return body.get_node("Damageable") as Damageable if body else null


func _hold(enemy: EnemyCube) -> void:
	if _held != enemy and is_instance_valid(_held) and _held.hold.ally == _agent:
		_held.hold.ally = null
	_held = enemy
	if _held:
		_held.hold.ally = _agent


## O mutante livre mais perto; o que já segura conta como mais perto, para não trocar à toa.
func _pick_to_hold() -> EnemyCube:
	var best: EnemyCube = null
	var best_score: float = INF
	for enemy: EnemyCube in _foes():
		if not enemy.hold.may_take(enemy, _agent):
			continue
		var to: Vector3 = enemy.global_position - _agent.global_position
		var score: float = to.length() * (HOLD_GRIP if enemy == _held else 1.0)
		if enemy.life.blocks(to):
			score += BLOCKED_COST
		if score < best_score:
			best = enemy
			best_score = score
	return best


func _nearest_to_player() -> Damageable:
	var best: EnemyCube = null
	var best_dist: float = INF
	for enemy: EnemyCube in _foes():
		var dist: float = enemy.global_position.distance_to(_squad.player.global_position)
		if dist < best_dist:
			best = enemy
			best_dist = dist
	if best:
		return best.life
	var body: Node3D = _aim.find_target()
	return body.get_node("Damageable") as Damageable if body else null


## Mutantes de pé que dá para acertar daqui.
func _foes() -> Array[EnemyCube]:
	var found: Array[EnemyCube] = []
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy and enemy.is_alive() and _aim.can_see(enemy):
			found.append(enemy)
	return found


## Quadros até o golpe mais próximo que vai acertar este agente; -1 se não há perigo.
func _find_threat() -> int:
	var soonest: int = data.notice_frames + 1
	var found: EnemyCube = null
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null:
			continue
		var left: int = enemy.frames_to_hit(_agent.damageable)
		if left >= 0 and left < soonest:
			soonest = left
			found = enemy
	if found and found != _threat:
		_will_dodge = randf() < data.dodge_chance
	_threat = found
	return soonest if found else -1


## O 5 cura quem precisa; o 1 escolhe a formação pelo momento.
func _use_ability() -> void:
	if _agent.number() == Squad.MEDIC:
		if _think == THINK_FRAMES and _ability().readiness() >= 1.0:
			if _ability().most_wounded(_squad.data.ai_heal_below) or _may_throw_flask():
				_ability().request()
		return
	if _think == THINK_FRAMES and _ability().has_wait() and _should_use():
		_ability().request()
		return
	if _agent.number() != Squad.LEADER or _squad.formation_chosen:
		return
	_formation_wait -= 1
	if _formation_wait > 0:
		return
	_formation_wait = data.formation_frames
	if _squad.average_health() < _squad.data.ai_turtle_below:
		_squad.set_formation(1)
	else:
		_squad.set_formation(2 if _target else 0)


## O 3 ajuda quem está ferido ou para um grupo perto; o 4 só joga longe da equipe.
func _should_use() -> bool:
	var own: AgentSkills = _agent.skills
	if own.value(&"base") > 0.0 and _squad.average_health() < _squad.data.ai_heal_below:
		return true
	if _target == null:
		return false
	var spot: Vector3 = _target.body().global_position
	if own.value(&"jam") > 0.0:
		return _agent.global_position.distance_to(spot) < 7.0
	if own.value(&"grenade") <= 0.0:
		return false
	if not SkillActions.is_clear(_squad.standing(), spot, Grenade.RADIUS + 1.2):
		return false
	return _agent.global_position.distance_to(spot) <= SkillActions.THROW_RANGE


## O 5 guarda a cura se alguém já perdeu um pouco: o frasco usa a mesma espera.
func _may_throw_flask() -> bool:
	return _target != null and _squad.average_health() > 0.9 and _ability().flask_is_safe()


func _ability() -> AgentAbility:
	return _agent.get_node("Ability") as AgentAbility


func _escape(left: int) -> Vector3:
	var away: Vector3 = _threat.way_out(_agent.global_position) * 1.0
	if left <= data.dodge_lead and _will_dodge and not _agent.is_dodging():
		_will_dodge = false
		_agent.move_intent = away
		_dodge.request()
	return away


func _travel() -> Vector3:
	var here: Vector3 = _agent.global_position
	_busy_reviving = false
	var fallen: AgentCube = _squad.nearest_down(here) if _agent.number() == Squad.MEDIC else null
	if fallen:
		_busy_reviving = here.distance_to(fallen.global_position) < 3.0
		return _go_to(fallen.global_position, 1.0)
	if _is_controlled():
		return _play_errand(here)
	var spot: Vector3 = _squad.slot_spot(_agent)
	if _squad.duties.has(_agent.number()):
		return _go_to(_squad.duties[_agent.number()], 0.4)
	var away: float = here.distance_to(spot)
	if away > _squad.orders.leash():
		_returning = true
	elif away < 0.8:
		_returning = false
	if _target == null or _returning:
		return _go_to(spot, 0.5)
	return _fight_position(here, _squad.orders.chases())


## Simulação: finaliza quem caiu, luta e, sem luta, segue com a tarefa.
func _play_errand(here: Vector3) -> Vector3:
	var prey: EnemyCube = _nearest_fallen(here)
	if prey:
		return _go_finish(prey)
	if _target == null and errand.is_finite():
		return _go_to(errand, 0.5)
	return _fight_position(here, true) if _target else Vector3.ZERO


## O caído à vista que dá tempo de finalizar antes de levantar.
func _nearest_fallen(here: Vector3) -> EnemyCube:
	var best: EnemyCube = null
	var best_dist: float = FINISH_RANGE
	for node: Node in get_tree().get_nodes_in_group(Damageable.GROUP):
		var enemy: EnemyCube = node.get_parent() as EnemyCube
		if enemy == null or not enemy.life.is_fallen() or enemy.fall.held:
			continue
		var dist: float = here.distance_to(enemy.global_position)
		var walk: float = dist / _agent.stats.move_speed * Engine.physics_ticks_per_second
		if dist < best_dist and walk < enemy.fall.left and _aim.can_see(enemy):
			best = enemy
			best_dist = dist
	return best


func _go_finish(prey: EnemyCube) -> Vector3:
	var to: Vector3 = prey.global_position - _agent.global_position
	to.y = 0.0
	if to.length() < AgentFinish.DATA.reach and not _agent.is_busy():
		_aim.forced_direction = to.normalized()
		if _agent.finish.try_start():
			return Vector3.ZERO
	return _go_to(prey.global_position, 0.6)


## Perto demais recua, e anda de lado se a linha de tiro está tapada. Só vai até um alvo
## longe quando `chase`; senão, atira do lugar.
func _fight_position(here: Vector3, chase: bool) -> Vector3:
	var to: Vector3 = _target.body().global_position - here
	to.y = 0.0
	var dist: float = to.length()
	var dir: Vector3 = to / dist if dist > 0.001 else _agent.facing()
	var side: Vector3 = dir.cross(Vector3.UP) * _strafe
	if _agent.is_on_wall() and randf() < 0.05:
		_strafe = -_strafe
	if _out_of_ammo():
		return dir if dist > 1.2 else Vector3.ZERO
	var wanted: float = _agent.shot.magazine.data.ai_distance
	if _target.blocks(dir):
		return (side + dir * 0.2).normalized()
	if dist < wanted - 1.5 and _aim.can_see(_target.body()):
		return (side * 0.7 - dir).normalized()
	if chase and (dist > wanted + 1.0 or not _aim.can_see(_target.body())):
		return _steer.steer(_agent, dir, dist, BODY)
	return side * 0.7 if _ally_in_line(dir) else Vector3.ZERO


func _go_to(spot: Vector3, near: float) -> Vector3:
	var to: Vector3 = spot - _agent.global_position
	to.y = 0.0
	if to.length() <= near:
		return Vector3.ZERO
	return _steer.steer(_agent, to.normalized(), to.length(), BODY)


## Ninguém da equipe se empilha.
func _spread_out() -> Vector3:
	var push: Vector3 = Vector3.ZERO
	for other: AgentCube in _squad.standing():
		var away: Vector3 = _agent.global_position - other.global_position
		away.y = 0.0
		if other != _agent and away.length() < PERSONAL_SPACE and away.length() > 0.01:
			push += away.normalized() * (1.0 - away.length() / PERSONAL_SPACE)
	return push


func _out_of_ammo() -> bool:
	var mag: WeaponMagazine = _agent.shot.magazine
	return mag.is_empty() and not mag.has_reserve()


func _shoot(in_danger: bool) -> void:
	var gun: AgentShot = _agent.shot
	if in_danger or _busy_reviving or _target == null:
		if gun.is_aiming():
			gun.cancel()
		if _target == null and gun.magazine.rounds < gun.magazine.data.magazine_size:
			gun.reload()
		return
	var to: Vector3 = _target.body().global_position - _agent.global_position
	to.y = 0.0
	if _out_of_ammo():
		if to.length() < 1.6 + _target.extra_radius and not _agent.is_busy():
			_aim.forced_direction = to.normalized()
			_attack.request()
		return
	var dir: Vector3 = to.normalized().rotated(Vector3.UP, _error)
	_aim.forced_direction = dir
	if _target.blocks(dir):
		gun.cancel()
		return
	if not gun.is_aiming():
		_pause -= 1
		if _pause <= 0 and to.length() <= gun.shot.reach and not _ally_in_line(dir):
			_error = deg_to_rad(randf_range(-data.aim_error_deg, data.aim_error_deg)) * _looseness()
			_burst = data.burst_frames
			gun.begin_aim()
		return
	if _ally_in_line(dir):
		gun.cancel()
		_pause = THINK_FRAMES
		return
	_burst -= 1
	if not gun.magazine.data.automatic or _burst <= 0:
		gun.release()
		_pause = int(randi_range(data.pause_min, data.pause_max) * _looseness())


## Se o tiro, com o desvio da arma, pode pegar alguém da equipe.
func _ally_in_line(dir: Vector3) -> bool:
	var gun: AgentShot = _agent.shot
	var margin: float = deg_to_rad(gun.magazine.data.spread_deg + 3.0)
	for angle: float in [0.0, margin, -margin]:
		var hit: Dictionary = _aim.cast(dir.rotated(Vector3.UP, angle), gun.shot.reach)
		var who: Damageable = AgentAim.damageable_of(hit)
		if who and who.team == Damageable.Team.AGENT:
			return true
	return false


## Caminho Comando do 1: sob ordem, o aliado demora menos e erra menos.
func _looseness() -> float:
	if _squad.orders.kind == SquadOrders.Kind.FOLLOW:
		return 1.0
	return 1.0 - _squad.skill(Squad.LEADER, &"command")
