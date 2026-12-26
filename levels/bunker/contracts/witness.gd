class_name Witness
extends CharacterBody3D
## A testemunha solta: anda atrás da equipe pelo caminho dos aliados, apanha e morre. Não luta.

signal silenced

const DATA: ObjectiveData = preload("res://data/contracts/objectives.tres")
const BODY: float = 0.35
const TALL: float = 1.1
const ACCEL: float = 40.0
const TURN: float = 0.25
const HURT_FRAMES: int = 10
## Velocidade em que cada passo foi desenhado.
const WALK_PACE: float = 2.6
const RUN_PACE: float = 5.0

var life: WitnessLife = WitnessLife.new()

var _squad: Squad
var _look: WitnessBody
var _walking: bool = false
var _hurt_left: int = 0
var _steer: WallSteer = WallSteer.new()
var _guard: WallGuard = WallGuard.new()
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)


## Assume o corpo que estava amarrado, no mesmo lugar e virado para o mesmo lado.
func setup(squad: Squad, look: WitnessBody) -> Witness:
	_squad = squad
	_look = look
	name = "Witness"
	collision_layer = AgentCube.BODY_LAYER
	collision_mask = WallSteer.WALLS
	var shape: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = BODY
	capsule.height = TALL
	shape.shape = capsule
	shape.position.y = TALL * 0.5
	add_child(shape)
	life.name = "Damageable"
	life.team = Damageable.Team.AGENT
	life.max_health = DATA.witness_life
	life.slots = squad.strikes
	life.damaged.connect(_on_damaged)
	life.died.connect(_on_died)
	add_child(life)
	for agent: AgentCube in squad.members:
		# Ela não barra a equipe, nem a equipe a ela.
		add_collision_exception_with(agent)
		agent.add_collision_exception_with(self)
	return self


func _ready() -> void:
	life.aggro = _squad.player.stats.ally_aggro
	add_to_group(ShopFront.CROWD)
	_look.untie()
	_look.reparent(self)
	_look.position = Vector3.ZERO


func is_alive() -> bool:
	return life.is_alive()


func _physics_process(delta: float) -> void:
	if not is_alive():
		return
	_guard.keep_out(self)
	_hurt_left = maxi(_hurt_left - 1, 0)
	_look.scale = _look.scale.lerp(Vector3.ONE, 0.2)
	var way: Vector3 = _wanted()
	velocity = MovementMath.step_velocity(velocity, way, ACCEL, ACCEL, delta)
	velocity.y = MovementMath.fall(self, _gravity, delta)
	var before: Vector3 = global_position
	move_and_slide()
	WallGuard.unstick(self, way, before)
	_show_step()


## Para onde ir neste quadro: perto de quem a equipe segue, e fora do perigo marcado no chão.
func _wanted() -> Vector3:
	var lead: AgentCube = _leader()
	if lead == null:
		return Vector3.ZERO
	_steer.danger = _squad.hazard
	_steer.danger_radius = _squad.hazard_radius + BODY if _squad.hazard_radius > 0.0 else 0.0
	var from: Vector3 = global_position - _squad.hazard
	from.y = 0.0
	if _steer.danger_radius > 0.0 and from.length() < _steer.danger_radius:
		return _steer.leave(self, BODY) * DATA.witness_speed
	var to: Vector3 = lead.global_position - global_position
	to.y = 0.0
	var gap: float = to.length()
	_walking = gap > (DATA.witness_near if _walking else DATA.witness_far)
	if not _walking:
		return Vector3.ZERO
	var pace: float = 1.0 if gap > DATA.witness_run else 0.6
	return _steer.steer(self, to / gap, gap, BODY) * DATA.witness_speed * pace


func _leader() -> AgentCube:
	if not _squad.player.is_down():
		return _squad.player
	var up: Array[AgentCube] = _squad.standing()
	return up[0] if not up.is_empty() else null


func _show_step() -> void:
	var speed: float = Vector2(get_real_velocity().x, get_real_velocity().z).length()
	if speed > 0.4:
		var angle: float = atan2(velocity.x, velocity.z)
		_look.global_rotation.y = lerp_angle(_look.global_rotation.y, angle, TURN)
	if speed > 3.6:
		_look.play("sprint", speed / RUN_PACE)
	elif speed > 0.4:
		_look.play("walk", speed / WALK_PACE)
	else:
		_look.play("idle")


func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	velocity += direction * hit.knockback * 0.6
	if _hurt_left == 0:
		_hurt_left = HURT_FRAMES
		_look.scale = Vector3(1.2, 0.8, 1.2)
		Sfx.once(self, &"hurt", -14.0)


func _on_died() -> void:
	collision_layer = 0
	velocity = Vector3.ZERO
	life.remove_from_group(Damageable.GROUP)
	_look.scale = Vector3.ONE
	_look.play("die")
	silenced.emit()
