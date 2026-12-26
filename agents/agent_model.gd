class_name AgentModel
extends Node3D
## Corpo animado do agente. Só observa o agente e escolhe a pose; nenhuma regra mora aqui.
## Quem escolhe o corpo certo para o número é o AgentLook.

const TREE_ROOT: String = "parameters/"
const LOOPS: Array[String] = ["idle", "run", "run_aim", "aim", "downed", "reload"]
const BASE: Array[String] = [
	"idle",
	"run",
	"run_aim",
	"aim",
	"attack_light_1",
	"attack_light_2",
	"attack_heavy",
	"dodge",
	"death",
	"downed",
]
const UPPER: Array[String] = ["aim", "shoot", "hurt", "reload"]
## Toda finalização de golpe do modelo entra sozinha pelo começo do nome; a de tiro usa a mira.
const FINISHERS: String = "finish_"
const PACED: Array[String] = ["run", "run_aim", "reload"]
const COMBO: Array[String] = ["attack_light_1", "attack_light_2", "attack_heavy"]
## Ossos que devolvem o tronco para a mira quando o quadril segue o passo.
const TWIST_BONES: Array[String] = ["Waist", "Spine01", "Spine02"]
const HAND: String = "R_Hand"
const HEAD: String = "Head"
const SHOULDERS: Array[String] = ["R_Upperarm", "L_Upperarm"]
const MOVING_SPEED: float = 0.6
## Acima disto o passo de mira deslizaria: as pernas passam a correr.
const MAX_AIM_PACE: float = 1.6
const HURT_FRAMES: int = 16
const FAST_FADE: float = 0.05
const SLOW_FADE: float = 0.12
## Do chão até ficar em pé.
const RISE_FADE: float = 0.4
## Segundo da queda em que a cabeça já está na altura de quem espera de joelhos: o ferido que
## ninguém mais levanta tomba dali, sem ficar de pé antes.
const SLUMP: float = 0.36
const SLUMP_FADE: float = 0.2
## Quanto o amassado do acerto passa do cubo para o corpo.
const SQUASH_SHARE: float = 0.3
## Tiro final: quanto do giro é do tronco (o resto é dos ombros), os limites e a pressa.
const LEAN_SHARE: float = 0.35
const MAX_LEAN: float = 0.35
const MAX_YAW: float = 0.5
const MAX_DROP: float = 1.2
const HEAD_DOWN: float = 0.3
const DROP_STEP: float = 1.0 / 14.0
## Tranco de quem apanha, em radianos por quadro.
const HURT_KICK: float = 0.09

## Textura com o número, quando o corpo é emprestado do agente 1.
@export var skin: Texture2D
@export var model_scale: float = 1.4
## Velocidade em que o passo de cada animação foi feito.
@export var run_speed: float = 6.2
@export var aim_speed: float = 3.72
## Depois do tiro, segura a arma erguida por estes quadros.
@export var hold_aim_frames: int = 24
## Quanto as barras sobem, porque o corpo é mais alto que o cubo.
@export var bars_lift: float = 0.42

## O agente que este corpo mostra; o AgentLook preenche antes de pôr na cena.
var agent: AgentCube

var _base_name: String = ""
var _upper_name: String = ""
var _upper_mix: float = 0.0
var _aim_left: int = 0
var _hurt_left: int = 0
var _twist: float = 0.0
## De 0 a 1: quanto a arma já desceu para o corpo no chão.
var _drop: float = 0.0
var _reload_length: float = 1.0
var _death_length: float = 1.0
## O Meteoro acertou: o clarão cobre o tombo, e a fumaça abre com ele já no chão.
var _flattened: bool = false
var _backwards: bool = false
var _gesture: AgentGesture = AgentGesture.new()
var _sway: BodySway = BodySway.new()
var _tree: AnimationTree = AnimationTree.new()
var _base: AnimationNodeTransition
var _meshes: Array[MeshInstance3D] = []
var _bars: Array[Node3D] = []
var _body: Node3D
var _cube: MeshInstance3D
var _visor: Node3D
var _attack: AgentAttack
var _shot: AgentShot

@onready var _rig: Node3D = $Rig
@onready var _skeleton: Skeleton3D = $Rig/Armature/Skeleton3D
@onready var _muzzle: Node3D = $Rig/Armature/Skeleton3D/Hand/Muzzle


## Ângulo do quadril (até 90 graus) e se o passo anda de costas, para mirar num lado e andar
## em outro. `angle` é a direção do passo vista da mira.
static func hip_turn(angle: float, was_backwards: bool) -> Dictionary:
	var limit: float = deg_to_rad(80.0 if was_backwards else 100.0)
	var backwards: bool = absf(angle) > limit
	var turn: float = wrapf(angle + PI, -PI, PI) if backwards else angle
	return {"turn": turn, "backwards": backwards}


func _ready() -> void:
	_body = agent.get_node("Body") as Node3D
	_cube = _body.get_node("Mesh") as MeshInstance3D
	_visor = _body.get_node("Visor") as Node3D
	_attack = agent.get_node("Attack") as AgentAttack
	_shot = agent.get_node("Shot") as AgentShot
	_skeleton.modifier_callback_mode_process = (Skeleton3D.MODIFIER_CALLBACK_MODE_PROCESS_PHYSICS)
	for node: Node in _rig.find_children("*", "MeshInstance3D", true, false):
		_meshes.append(node as MeshInstance3D)
		_wear(node as MeshInstance3D)
	for bar: String in ["ReloadBar", "GasBar"]:
		_bars.append(agent.get_node(bar) as Node3D)
	_build_tree()
	_shot.fired.connect(_on_fired)
	agent.finish.fired.connect(_on_fired.bind(null))
	agent.gestured.connect(_gesture.start)
	(agent.get_node("Damageable") as Damageable).damaged.connect(_on_damaged)
	_show(true)


## Sai de cena e devolve o cubo.
func take_off() -> void:
	_show(false)
	queue_free()
	set_physics_process(false)


func base_animation() -> String:
	return _base_name


## Animação do tronco, ou vazio quando o corpo todo segue a mesma.
func upper_animation() -> String:
	return _upper_name if _upper_mix > 0.0 else ""


## O gesto da mecânica do número, ou vazio.
func gesture() -> StringName:
	return _gesture.current()


func _arm_is_free() -> bool:
	var fights: bool = agent.is_down() or agent.is_busy() or _attack.is_attacking()
	return not fights and _aim_left == 0 and not _shot.magazine.is_reloading()


func muzzle_position() -> Vector3:
	return _muzzle.global_position


## Para onde o cano aponta.
func barrel() -> Vector3:
	return -_muzzle.global_basis.z.normalized()


## Cópia parada do corpo, que some: rastro da esquiva.
func leave_ghost(mat: StandardMaterial3D) -> Node3D:
	mat.albedo_color.a *= 0.5
	# Sem isto, as peças de dentro somam e o rastro fica branco.
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
	var ghost: Node3D = _skeleton.duplicate() as Node3D
	for node: Node in ghost.find_children("*", "MeshInstance3D", true, false):
		var mesh: MeshInstance3D = node as MeshInstance3D
		mesh.material_override = mat
		mesh.material_overlay = null
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	agent.get_parent().add_child(ghost)
	ghost.global_transform = _skeleton.global_transform
	return ghost


func _physics_process(delta: float) -> void:
	_mirror_cube()
	# Caído, o agente para de contar a pausa do impacto; a queda não pode ficar presa nela.
	var frozen: bool = agent.hitstop.is_frozen() and not agent.is_down()
	if not frozen:
		var aims: bool = _shot.is_aiming() or agent.finish.is_shooting()
		_aim_left = hold_aim_frames if aims else maxi(_aim_left - 1, 0)
		_hurt_left = maxi(_hurt_left - 1, 0)
		_pick_base()
		_pick_upper()
		_gesture.step(_arm_is_free())
	_turn_hips(0.0 if frozen else delta)
	_tree.advance(0.0 if frozen else delta)
	_untwist_torso()
	_aim_down(frozen)
	_gesture.pose(_skeleton)
	_lean(frozen)


## Muda o material do próprio modelo, que é um só para todos.
## O número só troca no uniforme; equipamento preso ao corpo guarda a própria cor.
func _wear(mesh: MeshInstance3D) -> void:
	BodySkin.wear(mesh, Color.WHITE, skin if mesh.name.begins_with("agente") else null)


func _show(on: bool) -> void:
	visible = on
	_cube.visible = not on
	_visor.visible = not on
	var lift: float = bars_lift if on else 0.0
	for bar: Node3D in _bars:
		if not bar.has_meta(&"height"):
			bar.set_meta(&"height", bar.position.y)
		bar.position.y = float(bar.get_meta(&"height")) + lift


## Clarão, transparência e amassado continuam sendo do cubo escondido; o corpo copia.
func _mirror_cube() -> void:
	# O golpe pisca por cima do gás.
	var over: Material = _cube.material_overlay if _cube.material_overlay else agent.gas.glow
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = over
		MeshFade.put(mesh, _cube.transparency)


## O corpo pende em volta dos pés e a cabeça vem atrás. Caído, ele já está no chão.
func _lean(frozen: bool) -> void:
	if not frozen:
		_sway.step(Vector3.ZERO if agent.is_down() else _flat_velocity())
	var facing: Basis = Basis(Vector3.UP, rotation.y)
	var size: Vector3 = Vector3.ONE.lerp(_cube.scale, SQUASH_SHARE) * model_scale
	_rig.basis = _sway.body(facing) * Basis.from_scale(size)
	BoneTurn.turn(_skeleton, HEAD, _sway.head(facing))


func _pick_base() -> void:
	var speed: float = _flat_velocity().length()
	var next: String = "idle"
	var fade: float = SLOW_FADE
	if agent.is_down():
		next = "downed" if _can_be_saved() else "death"
	elif agent.bind.is_dazed():
		next = "downed"
	elif agent.finish.is_active() and not agent.finish.is_shooting():
		next = agent.finish.finisher.clip
		fade = FAST_FADE
	elif agent.is_dodging():
		next = "dodge"
		fade = FAST_FADE
	elif _attack.is_attacking():
		next = COMBO[clampi(_attack.get_combo_index(), 0, COMBO.size() - 1)]
		fade = FAST_FADE
	elif speed > MOVING_SPEED:
		var walks: bool = _aim_left > 0 and speed <= aim_speed * MAX_AIM_PACE
		next = "run_aim" if walks else "run"
	elif _aim_left > 0:
		next = "aim"
	if _base_name in ["downed", "death"] and next != "downed" and not agent.is_down():
		fade = RISE_FADE
	if next == "death" and _base_name != next:
		var slumps: bool = _base_name == "downed"
		var start: float = SLUMP if slumps else 0.0
		fade = SLUMP_FADE if slumps else fade
		_tree.set(TREE_ROOT + "death_from/seek_request", _death_length if _flattened else start)
	_play_base(next, fade)
	var pace: float = clampf(speed / run_speed, 0.35, 1.4)
	var aim_pace: float = clampf(speed / aim_speed, 0.35, MAX_AIM_PACE)
	_tree.set(TREE_ROOT + "run_pace/scale", -pace if _backwards else pace)
	_tree.set(TREE_ROOT + "run_aim_pace/scale", -aim_pace if _backwards else aim_pace)


## De joelhos só enquanto alguém ainda pode levantá-lo.
func _can_be_saved() -> bool:
	return agent.waits_for_medic and not (agent.down_clock and agent.down_clock.lost)


func _play_base(next: String, fade: float) -> void:
	if next == _base_name:
		return
	_base_name = next
	_base.xfade_time = fade
	_tree.set(TREE_ROOT + "base/transition_request", next)


## Tronco por cima das pernas: mira, coice e tranco. Golpe, esquiva e queda usam o corpo todo.
func _pick_upper() -> void:
	var finishes: bool = agent.finish.is_shooting()
	var whole: bool = agent.is_down() or (agent.is_busy() and not finishes)
	whole = whole or agent.bind.is_dazed()
	var reloads: bool = _shot.magazine.is_reloading() and not _shot.is_aiming() and not finishes
	var wants: bool = not whole and (reloads or _aim_left > 0 or _hurt_left > 0)
	if wants:
		if reloads:
			_tree.set(TREE_ROOT + "reload_pace/scale", _reload_pace())
			_play_upper("reload")
		elif _aim_left == 0:
			_play_upper("hurt")
		elif _upper_name != "shoot":
			_play_upper("aim")
	_upper_mix = move_toward(_upper_mix, 1.0 if wants else 0.0, 0.34 if whole else 0.2)
	_tree.set(TREE_ROOT + "mix/blend_amount", _upper_mix)


## A animação dura o mesmo que a recarga da arma, com ou sem melhoria.
func _reload_pace() -> float:
	return _reload_length * Engine.physics_ticks_per_second / _shot.magazine.reload_frames()


func _play_upper(next: String) -> void:
	if next == _upper_name:
		return
	_upper_name = next
	_tree.set(TREE_ROOT + "upper/transition_request", next)


func _turn_hips(delta: float) -> void:
	var wanted: float = 0.0
	var walk: Vector3 = _flat_velocity()
	if _aim_left > 0 and _base_name in ["run", "run_aim"] and walk.length() > MOVING_SPEED:
		var angle: float = agent.facing().signed_angle_to(walk, Vector3.UP)
		var hips: Dictionary = hip_turn(angle, _backwards)
		_backwards = hips["backwards"]
		wanted = hips["turn"]
	else:
		_backwards = false
	_twist = lerpf(_twist, wanted, 1.0 - exp(-18.0 * delta))
	rotation.y = _body.rotation.y + PI + _twist


func _untwist_torso() -> void:
	if absf(_twist) < 0.01:
		return
	var back: Quaternion = Quaternion(Vector3.UP, -_twist / TWIST_BONES.size())
	for bone_name: String in TWIST_BONES:
		var bone: int = _skeleton.find_bone(bone_name)
		var parent: int = _skeleton.get_bone_parent(bone)
		var above: Quaternion = (
			_skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion()
		)
		var local: Quaternion = _skeleton.get_bone_pose_rotation(bone)
		_skeleton.set_bone_pose_rotation(bone, above.inverse() * back * above * local)


## No tiro final, aponta para o corpo no chão: o tronco e a cabeça acompanham, e os ombros
## descem os braços até o cano passar por ele.
func _aim_down(frozen: bool) -> void:
	if not frozen:
		_drop = move_toward(_drop, 1.0 if agent.finish.is_shooting() else 0.0, DROP_STEP)
	if _drop <= 0.0:
		return
	var weight: float = smoothstep(0.0, 1.0, _drop)
	var point: Vector3 = _skeleton.to_local(agent.finish.point())
	var yaw: float = clampf(-_miss(point, TWIST_BONES[1]).x, -MAX_YAW, MAX_YAW)
	_turn_all(TWIST_BONES, Vector3.UP, yaw * weight / TWIST_BONES.size())
	var lean: float = clampf(_miss(point, TWIST_BONES[1]).y * LEAN_SHARE, -MAX_LEAN, MAX_LEAN)
	_turn_all(TWIST_BONES, Vector3.RIGHT, lean * weight / TWIST_BONES.size())
	_turn_all([HEAD], Vector3.RIGHT, HEAD_DOWN * weight)
	var drop: float = clampf(_miss(point, SHOULDERS[0]).y, -MAX_DROP, MAX_DROP)
	_turn_all(SHOULDERS, Vector3.RIGHT, drop * weight)


func _turn_all(bones: Array[String], axis: Vector3, angle: float) -> void:
	for bone_name: String in bones:
		BoneTurn.turn(_skeleton, bone_name, Quaternion(axis, angle))


## Quanto o cano passa longe do ponto, em ângulo e girando em volta deste osso: x para o lado
## esquerdo, y para cima.
func _miss(point: Vector3, pivot_name: String) -> Vector2:
	var hand: Transform3D = _skeleton.get_bone_global_pose(_skeleton.find_bone(HAND))
	var pivot: Vector3 = _skeleton.get_bone_global_pose(_skeleton.find_bone(pivot_name)).origin
	var gun: Transform3D = hand * _muzzle.transform
	var from: Vector3 = gun.origin - pivot
	var line: Vector3 = -gun.basis.z
	var to: Vector3 = point - pivot
	return Vector2(
		_angle_off(Vector2(from.z, from.x), Vector2(line.z, line.x), Vector2(to.z, to.x)),
		_angle_off(Vector2(from.z, from.y), Vector2(line.z, line.y), Vector2(to.z, to.y))
	)


## No plano, com o centro do giro na origem: ângulo entre a linha que sai de `from` e o ponto.
static func _angle_off(from: Vector2, line: Vector2, to: Vector2) -> float:
	var slope: float = line.angle()
	# A linha do cano passa a esta distância do centro do giro, e não por ele.
	var beside: float = from.y * cos(slope) - from.x * sin(slope)
	return slope - to.angle() + asin(clampf(beside / maxf(to.length(), 0.01), -1.0, 1.0))


## Velocidade de verdade no chão: contra a parede, as pernas param.
func _flat_velocity() -> Vector3:
	var real: Vector3 = agent.get_real_velocity()
	return Vector3(real.x, 0.0, real.z)


func _on_fired(_target: Damageable) -> void:
	_aim_left = hold_aim_frames
	_muzzle.add_child(MuzzleFlash.lit(agent.driven))
	_upper_name = "shoot"
	_tree.set(TREE_ROOT + "upper/transition_request", "shoot")


## O tranco nunca prende: some se o agente mira, bate ou esquiva.
func _on_damaged(hit: AttackData, direction: Vector3, _point: Vector3) -> void:
	_flattened = hit.death == AttackData.Death.METEOR
	_sway.kick(direction, HURT_KICK)
	if _aim_left > 0 or agent.is_busy() or _shot.magazine.is_reloading():
		return
	_hurt_left = HURT_FRAMES
	_upper_name = "hurt"
	_tree.set(TREE_ROOT + "upper/transition_request", "hurt")


func _build_tree() -> void:
	var player: AnimationPlayer = _rig.get_node("AnimationPlayer") as AnimationPlayer
	for clip: String in LOOPS:
		player.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	_reload_length = player.get_animation("reload").length
	_death_length = player.get_animation("death").length
	var blend: AnimationNodeBlendTree = AnimationNodeBlendTree.new()
	var whole: Array[String] = BASE.duplicate()
	for clip: String in player.get_animation_list():
		if clip.begins_with(FINISHERS):
			whole.append(clip)
	_base = _add_choice(blend, "base", whole)
	var upper: AnimationNodeTransition = _add_choice(blend, "upper", UPPER)
	upper.xfade_time = FAST_FADE
	var mix: AnimationNodeBlend2 = AnimationNodeBlend2.new()
	mix.filter_enabled = true
	for bone: int in _skeleton.get_bone_count():
		if _is_above_waist(bone):
			var path: String = "Armature/Skeleton3D:" + _skeleton.get_bone_name(bone)
			mix.set_filter_path(NodePath(path), true)
	blend.add_node("mix", mix)
	blend.connect_node("mix", 0, "base")
	blend.connect_node("mix", 1, "upper")
	blend.connect_node("output", 0, "mix")
	_tree.tree_root = blend
	_tree.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_rig.add_child(_tree)
	_tree.anim_player = _tree.get_path_to(player)
	_tree.active = true


func _add_choice(
	blend: AnimationNodeBlendTree, title: String, clips: Array[String]
) -> AnimationNodeTransition:
	var choice: AnimationNodeTransition = AnimationNodeTransition.new()
	choice.input_count = clips.size()
	choice.allow_transition_to_self = true
	blend.add_node(title, choice)
	for i: int in clips.size():
		var clip: AnimationNodeAnimation = AnimationNodeAnimation.new()
		clip.animation = clips[i]
		var source: String = "%s_%s" % [title, clips[i]]
		blend.add_node(source, clip)
		choice.set_input_name(i, clips[i])
		if clips[i] in PACED:
			source = _wrap(blend, clips[i] + "_pace", AnimationNodeTimeScale.new(), source)
		elif clips[i] == "death":
			source = _wrap(blend, "death_from", AnimationNodeTimeSeek.new(), source)
		blend.connect_node(title, i, source)
	return choice


func _wrap(
	blend: AnimationNodeBlendTree, title: String, node: AnimationNode, source: String
) -> String:
	blend.add_node(title, node)
	blend.connect_node(title, 0, source)
	return title


func _is_above_waist(bone: int) -> bool:
	while bone >= 0:
		if _skeleton.get_bone_name(bone) == TWIST_BONES[0]:
			return true
		bone = _skeleton.get_bone_parent(bone)
	return false
