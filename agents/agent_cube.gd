class_name AgentCube
extends CharacterBody3D
## Agente do protótipo (um cubo). Lê o mapa de ações quando é o jogador.

## Usou a mecânica do número; quem desenha o corpo escolhe a pose (AgentGesture).
signal gestured(kind: StringName)
## Um mutante o finalizou no chão: não levanta mais nesta missão.
signal finished_off

## Camada de colisão dos agentes; quem cai sai dela, para não barrar tiro nem passo.
const BODY_LAYER: int = 4

@export var stats: AgentStats
@export var camera_path: NodePath
## Controlado pelo jogador. Pode mudar no meio do combate.
@export var is_player: bool = true:
	set(value):
		is_player = value
		if is_node_ready():
			_marker.setup(is_player, tag, pilot.slot)
## Número e nota do agente, ex.: "1A".
@export var tag: String = "1A"

## A câmera, só em quem o jogador controla.
var camera: IsoCamera
var steps: AgentSteps = AgentSteps.new()
## De quem vem o comando quando é um jogador.
var pilot: Pilot = Pilot.main()
## Convidado longe demais: não anda mais nesta direção. Zero = livre.
var leash: Vector3 = Vector3.ZERO
## Último quadro em que curou ou levantou alguém.
var last_aid_frame: int = -1000
## Congela só este agente por alguns quadros no acerto.
var hitstop: HitstopClock = HitstopClock.new()
var wallet: Wallet = Wallet.new()
## O que aprendeu nos caminhos do número.
var skills: AgentSkills = AgentSkills.new()
## Preso ou lento pelo controlador.
var bind: AgentBind = AgentBind.new()
## Finaliza mutante caído.
var finish: AgentFinish = AgentFinish.new()
## Falando no rádio: não atira.
var on_radio: bool = false
## Comandado por gente. Falso em aliado da IA; quem cuida disso é a equipe.
var driven: bool = true
## Tempo que tem no chão; nulo fora de uma equipe.
var down_clock: DownClock
## Se está numa luta sem fazer nada.
var idle: IdleWatch = IdleWatch.new()
## O mutante que veio finalizá-lo; nulo se ninguém veio.
var executioner: EnemyCube
## Há mutante acordado por perto da equipe; o rótulo do aliado some.
var in_fight: bool = false
## Fração da velocidade de andar (o golpe reduz enquanto acontece).
var move_multiplier: float = 1.0
## Velocidade a mais ou a menos por causa do gás.
var speed_multiplier: float = 1.0
## Direção pedida pela IA (no jogador, quem manda é o comando).
var move_intent: Vector3 = Vector3.ZERO
## Caído, espera ser levantado em vez de voltar sozinho.
var waits_for_medic: bool = false
## Velocidade a mais pela formação do líder.
var squad_speed: float = 1.0
## Velocidade a mais ou a menos por causa do chão (água).
var ground_speed: float = 1.0
## Velocidade que sobra para quem leva um peso nas costas.
var burden: float = 1.0
## Velocidade somada por fora (passo à frente do golpe, empurrão).
var extra_velocity: Vector3 = Vector3.ZERO

var _guard: WallGuard = WallGuard.new()
var _spawn: Vector3 = Vector3.ZERO
var _down_left: int = 0
var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)

var _sfx_hurt: AudioStreamPlayer = AudioStreamPlayer.new()
@onready var damageable: Damageable = $Damageable
@onready var shot: AgentShot = $Shot
@onready var gas: AgentGas = $Gas
@onready var _body: Node3D = $Body
@onready var _marker: AgentMarker = $Marker
@onready var _attack: AgentAttack = $Attack
@onready var _dodge: AgentDodge = $Dodge
@onready var _flash: HitFlash = $HitFlash
@onready var _model: AgentLook = $Model


func _ready() -> void:
	if stats == null:
		stats = AgentStats.new()
	if not camera_path.is_empty():
		camera = get_node_or_null(camera_path) as IsoCamera
	_marker.setup(is_player, tag, pilot.slot)
	_marker.add_to_group(ShopScreen.HUD)
	add_to_group(ShopFront.CROWD)
	_spawn = global_position
	damageable.revive(stats.max_health)
	damageable.max_attackers = stats.max_attackers
	damageable.aggro = 1.0 if is_player else stats.ally_aggro
	Sfx.dress(_sfx_hurt, &"hurt")
	add_child(_sfx_hurt)
	steps.name = "Steps"
	add_child(steps)
	skills.name = "Skills"
	add_child(skills)
	bind.name = "Bind"
	add_child(bind)
	finish.name = "Finish"
	add_child(finish)
	damageable.damaged.connect(_on_damaged)
	damageable.died.connect(_on_died)


func _physics_process(delta: float) -> void:
	_guard.keep_out(self)
	_reroll_in_editor()
	if is_down():
		_tick_down()
		return
	if hitstop.tick():
		return
	if finish.is_active():
		velocity = finish.step()
		move_and_slide()
		return
	if _dodge.is_active():
		velocity = _dodge.step()
		move_and_slide()
		return
	var dir: Vector3 = input_direction()
	var wanted: Vector3 = dir * stats.move_speed * move_multiplier * speed_multiplier
	wanted *= 1.0 + skills.value(&"speed")
	wanted *= _reload_slow() * squad_speed * ground_speed * gas.state.speed() * bind.speed()
	wanted *= burden * SlowTime.agent_pace()
	velocity = MovementMath.step_velocity(
		velocity, wanted, stats.acceleration, stats.deceleration, delta
	)
	velocity.y = MovementMath.fall(self, _gravity, delta)
	var walk: Vector3 = velocity
	velocity += extra_velocity * bind.speed()
	var before: Vector3 = global_position
	move_and_slide()
	WallGuard.unstick(self, walk, before)
	velocity = Vector3(walk.x, velocity.y, walk.z)
	if not shot.is_aiming() and not _attack.is_attacking():
		_face(dir, delta)


## Ferramenta de teste: outro corpo e outro poder na hora. No jogo exportado não existe.
func _reroll_in_editor() -> void:
	if not OS.has_feature("editor") or not is_player or pilot.is_guest() or is_down():
		return
	if not pilot.just_pressed(&"new_recruit"):
		return
	var kept: SkillSet = skills.learned
	new_recruit()
	skills.learned = kept
	skills.apply_body()


## Direção pedida no comando, já no chão do mundo.
func input_direction() -> Vector3:
	if not is_player:
		return move_intent
	var yaw: float = camera.get_yaw_deg() if camera else 45.0
	var dir: Vector3 = MovementMath.input_to_world(pilot.move(), yaw)
	return dir - leash * maxf(dir.dot(leash), 0.0)


## Direção para onde o agente está virado, no chão.
func facing() -> Vector3:
	return -_body.global_basis.z.normalized()


## Número do agente (o papel dele), tirado da placa.
func number() -> int:
	return tag.to_int()


## Vira outro número da mesma equipe, com a arma dele.
func become_number(value: int) -> void:
	become("%d%s" % [value, tag.right(1)])


## Troca a placa inteira, ex.: "2F".
func become(new_tag: String) -> void:
	tag = new_tag
	_marker.setup(is_player, tag, pilot.slot)
	shot.equip_for_number(number())


## Recruta novo no mesmo número: corpo e poder sorteados, vida e balas cheias.
func new_recruit() -> void:
	skills.learned = SkillSet.new()
	skills.boosts.clear()
	gas.new_run()
	damageable.revive(stats.max_health)
	shot.refill()


func collect(amount: int) -> void:
	wallet.add(amount)
	shot.play_coin()


func clear_dodge_cooldown() -> void:
	_dodge.clear_cooldown()


func is_attacking() -> bool:
	return _attack.is_attacking()


## Vira na hora para uma direção do chão (golpe e mira).
func face_now(dir: Vector3) -> void:
	_body.rotation.y = atan2(-dir.x, -dir.z)


func is_dodging() -> bool:
	return _dodge.is_active()


## Ocupado com golpe, esquiva ou finalização.
func is_busy() -> bool:
	return _attack.is_attacking() or is_dodging() or finish.is_active()


## Para golpe e mira na hora (a esquiva cancela tudo).
func interrupt_actions() -> void:
	_attack.cancel()
	shot.cancel()


func set_pose(pose: Vector3) -> void:
	_body.scale = pose


## Volta aos poucos à forma normal.
func relax_pose() -> void:
	_body.scale = _body.scale.lerp(Vector3.ONE, 0.25)


## Coice do tiro.
func recoil(dir: Vector3) -> void:
	velocity -= dir * stats.shot_recoil


## Rastro da esquiva: cópia do corpo que some.
func leave_ghost() -> void:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.95, 0.95, 0.92, 0.4)
	var ghost: Node3D = _model.leave_ghost(mat) if _model.is_shown() else _cube_ghost(mat)
	var tween: Tween = ghost.create_tween()
	tween.tween_property(mat, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(ghost.queue_free)


func _cube_ghost(mat: StandardMaterial3D) -> Node3D:
	var source: MeshInstance3D = _body.get_node("Mesh")
	var ghost: MeshInstance3D = MeshInstance3D.new()
	ghost.mesh = source.mesh
	ghost.material_override = mat
	ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	get_parent().add_child(ghost)
	ghost.global_transform = source.global_transform
	return ghost


func get_camera() -> IsoCamera:
	return camera


func _reload_slow() -> float:
	var mag: WeaponMagazine = shot.magazine
	return mag.data.reload_move_multiplier if mag.is_reloading() else 1.0


func is_down() -> bool:
	return not damageable.is_alive()


func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	hitstop.add_frames(hit.hitstop_frames)
	velocity += direction * hit.knockback
	_flash.flash()
	_sfx_hurt.volume_db = -3.0 if is_player else -16.0
	_sfx_hurt.play()
	if hit.hitstop_frames > 0:
		Rumble.pulse(self, Rumble.HEAVY if hit.is_heavy() else Rumble.LIGHT)
	if camera:
		camera.add_trauma(hit.shake_trauma, direction)


## Cai deitado, sem agir, até voltar no ponto de início.
func _on_died() -> void:
	Rumble.pulse(self, 1.0)
	interrupt_actions()
	gas.cancel()
	_dodge.cancel()
	_down_left = stats.respawn_frames
	velocity = Vector3.ZERO
	_body.rotation.x = PI * 0.5
	collision_layer = 0


## Fica de pé onde caiu, com parte da vida.
func get_up(health_fraction: float) -> void:
	_body.rotation.x = 0.0
	collision_layer = BODY_LAYER
	damageable.health = damageable.max_health * health_fraction


func _tick_down() -> void:
	if waits_for_medic:
		return
	_down_left -= 1
	if _down_left > 0:
		return
	global_position = _spawn
	get_up(1.0)
	wallet.inherit(stats.money_kept)
	new_recruit()


func _face(dir: Vector3, delta: float) -> void:
	if dir.length_squared() < 0.0001:
		return
	var wanted: float = atan2(-dir.x, -dir.z)
	var weight: float = 1.0 - exp(-stats.turn_sharpness * delta)
	_body.rotation.y = lerp_angle(_body.rotation.y, wanted, weight)
