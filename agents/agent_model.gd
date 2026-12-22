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
const PACED: Array[String] = ["run", "run_aim", "reload"]
const COMBO: Array[String] = ["attack_light_1", "attack_light_2", "attack_heavy"]
## Ossos que devolvem o tronco para a mira quando o quadril segue o passo.
const TWIST_BONES: Array[String] = ["Waist", "Spine01", "Spine02"]
const MOVING_SPEED: float = 0.6
## Acima disto o passo de mira deslizaria: as pernas passam a correr.
const MAX_AIM_PACE: float = 1.6
const HURT_FRAMES: int = 16
const FAST_FADE: float = 0.05
const SLOW_FADE: float = 0.12
## Do chão até ficar em pé.
const RISE_FADE: float = 0.4
## Quanto o amassado do acerto passa do cubo para o corpo.
const SQUASH_SHARE: float = 0.3

static var _skins: Dictionary[Texture2D, StandardMaterial3D] = {}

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
## O uniforme é quase preto: a borda acesa separa o corpo do chão.
@export var rim: float = 0.45

## O agente que este corpo mostra; o AgentLook preenche antes de pôr na cena.
var agent: AgentCube

var _base_name: String = ""
var _upper_name: String = ""
var _upper_mix: float = 0.0
var _aim_left: int = 0
var _hurt_left: int = 0
var _twist: float = 0.0
var _reload_length: float = 1.0
var _backwards: bool = false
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
		_light_edges(node as MeshInstance3D)
	for bar: String in ["ReloadBar", "GasBar"]:
		_bars.append(agent.get_node(bar) as Node3D)
	_build_tree()
	_shot.fired.connect(_on_fired)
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


func muzzle_position() -> Vector3:
	return _muzzle.global_position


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
		_aim_left = hold_aim_frames if _shot.is_aiming() else maxi(_aim_left - 1, 0)
		_hurt_left = maxi(_hurt_left - 1, 0)
		_pick_base()
		_pick_upper()
	_turn_hips(0.0 if frozen else delta)
	_tree.advance(0.0 if frozen else delta)
	_untwist_torso()


## Muda o material do próprio modelo, que é um só para todos.
func _light_edges(mesh: MeshInstance3D) -> void:
	for i: int in mesh.mesh.get_surface_count():
		var mat: StandardMaterial3D = mesh.mesh.surface_get_material(i) as StandardMaterial3D
		if mat and mat.albedo_texture:
			if skin and mesh.name.begins_with("agente"):
				mat = _with_skin(mat)
				mesh.set_surface_override_material(i, mat)
			mat.rim_enabled = true
			mat.rim = rim
			mat.rim_tint = 0.2


## Uma cópia por textura, dividida entre todos os agentes com o mesmo número.
func _with_skin(mat: StandardMaterial3D) -> StandardMaterial3D:
	if not _skins.has(skin):
		var copy: StandardMaterial3D = mat.duplicate() as StandardMaterial3D
		copy.albedo_texture = skin
		_skins[skin] = copy
	return _skins[skin]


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
	for mesh: MeshInstance3D in _meshes:
		mesh.material_overlay = _cube.material_overlay
		MeshFade.put(mesh, _cube.transparency)
	_rig.scale = Vector3.ONE.lerp(_cube.scale, SQUASH_SHARE) * model_scale


func _pick_base() -> void:
	var speed: float = _flat_velocity().length()
	var next: String = "idle"
	var fade: float = SLOW_FADE
	if agent.is_down():
		next = "downed" if agent.waits_for_medic else "death"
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
	if _base_name in ["downed", "death"] and not agent.is_down():
		fade = RISE_FADE
	_play_base(next, fade)
	var pace: float = clampf(speed / run_speed, 0.35, 1.4)
	var aim_pace: float = clampf(speed / aim_speed, 0.35, MAX_AIM_PACE)
	_tree.set(TREE_ROOT + "run_pace/scale", -pace if _backwards else pace)
	_tree.set(TREE_ROOT + "run_aim_pace/scale", -aim_pace if _backwards else aim_pace)


func _play_base(next: String, fade: float) -> void:
	if next == _base_name:
		return
	_base_name = next
	_base.xfade_time = fade
	_tree.set(TREE_ROOT + "base/transition_request", next)


## Tronco por cima das pernas: mira, coice e tranco. Golpe, esquiva e queda usam o corpo todo.
func _pick_upper() -> void:
	var whole: bool = agent.is_down() or agent.is_busy()
	var reloads: bool = _shot.magazine.is_reloading() and not _shot.is_aiming()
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


## Velocidade de verdade no chão: contra a parede, as pernas param.
func _flat_velocity() -> Vector3:
	var real: Vector3 = agent.get_real_velocity()
	return Vector3(real.x, 0.0, real.z)


func _on_fired(_target: Damageable) -> void:
	_aim_left = hold_aim_frames
	_muzzle.add_child(MuzzleFlash.new())
	_upper_name = "shoot"
	_tree.set(TREE_ROOT + "upper/transition_request", "shoot")


## O tranco nunca prende: some se o agente mira, bate ou esquiva.
func _on_damaged(_hit: AttackData, _direction: Vector3, _point: Vector3) -> void:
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
	var blend: AnimationNodeBlendTree = AnimationNodeBlendTree.new()
	_base = _add_choice(blend, "base", BASE)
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
			var pace: String = clips[i] + "_pace"
			blend.add_node(pace, AnimationNodeTimeScale.new())
			blend.connect_node(pace, 0, source)
			source = pace
		blend.connect_node(title, i, source)
	return choice


func _is_above_waist(bone: int) -> bool:
	while bone >= 0:
		if _skeleton.get_bone_name(bone) == TWIST_BONES[0]:
			return true
		bone = _skeleton.get_bone_parent(bone)
	return false
