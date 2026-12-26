class_name Patron
extends Node3D
## Um agente de folga no clube: conversa, bebe, fuma, serve ou toca. Só enfeite. O nó é o lugar dele
## (o banco, o copo da mesa); o corpo pode sair andando quando um acontecimento da base o chama
## (ver BaseRoutine), e o lugar fica.

## Todos comemoram juntos: o brinde do memorial ou a promoção de grau.
signal toasted(seconds: float)

enum Activity { TALK, DRINK, SMOKE, PIANO, BASS, DRUMS, SAX, BARTEND }

const MODEL: PackedScene = preload("res://levels/lobby/club_agent.glb")
const PROPS: String = "res://levels/lobby/props/%s.glb"
const MODEL_SCALE: float = 1.4
## Os laços dos músicos têm 57 quadros; duas batidas da música têm um pouco mais.
const MUSIC_PACE: float = 0.95 / (120.0 / 126.0)
const FADE: float = 0.25
const SMOKE: Color = Color(0.7, 0.7, 0.68, 0.5)
## O que está na mão: direção dos dedos para a frente, polegar para cima.
const GRIP_BASIS: Basis = Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0))
const GRIP: Vector3 = Vector3(-0.01, 0.065, -0.03)
const CLIPS: Dictionary[Activity, String] = {
	Activity.TALK: "sit_talk",
	Activity.DRINK: "sit_drink",
	Activity.SMOKE: "sit_smoke",
	Activity.PIANO: "piano",
	Activity.BASS: "bass",
	Activity.DRUMS: "drums",
	Activity.SAX: "sax",
	Activity.BARTEND: "bartend",
}
## Clipes feitos uma vez só; os outros são laços.
const GESTURES: Array[String] = [
	"greet",
	"serve",
	"refuse",
	"restock",
	"hop_off",
	"hop_on",
	"swivel",
	"sit_gulp",
	"sit_toast",
	"sit_wake",
	"vomit",
	"wipe",
	"shove",
	"shoved",
	"punch_r",
	"punch_l",
	"hit_r",
	"hit_l",
	"swing",
	"duck",
	"uppercut",
	"knockdown",
	"get_up",
	"sore_hand",
	"salute",
]
## Laços em que a mão anda menos de meio pixel por quadro: podem ir em passo largo, a cerca de 30
## por segundo, sem ninguém ver. Banda, conversa com gesto e o que o barman faz vão a cada quadro.
const CALM: Array[String] = [
	"sit_listen",
	"sit_drink",
	"sit_smoke",
	"lean",
	"bartend",
	"sit_watch",
	"sit_sleep",
	"stand",
	"lying",
	"sway",
	"sit_woozy"
]
const CALM_STEP: float = 0.025
## Quanto dá para virar no banco para olhar uma confusão.
const LOOK_AROUND: float = 1.35
const SKINS: Dictionary[int, String] = {
	2: "res://agents/agent_2/agent_2_agente_1_basecolor.jpg",
	3: "res://agents/agent_3/agent_3_skin.jpg",
	4: "res://agents/agent_4/agent_4_agente_1_basecolor.jpg",
	5: "res://agents/agent_5/agent_5_skin.jpg",
}

@export var tag: String = "1C"
@export var activity: Activity = Activity.TALK
## Sentado num banco, em vez de em pé.
@export var seated: bool = true
## Altura do assento acima do banco comum: o balcão pede um banco alto.
@export var seat_lift: float = 0.0
## Ocupa lugar no chão.
@export var solid: bool = true

## Fora da tela ele não mexe um osso; o tempo fica guardado e ele volta no compasso.
var on_screen: bool = true:
	set(value):
		on_screen = value
		_show_body()
## Foi embora: o lugar está vago.
var is_away: bool = false:
	set(value):
		is_away = value
		_show_body()
## Passeando na frente da câmera do balcão.
var is_hidden: bool = false:
	set(value):
		is_hidden = value
		_show_body()
## Um acontecimento manda no corpo dele.
var is_busy: bool = false
## A música parou: quem toca para também, e retoma do mesmo compasso.
var is_hushed: bool = false:
	set(value):
		if value == is_hushed or not _plays_music():
			return
		is_hushed = value
		_hush()

var _owed: float = 0.0
var _cheer_left: float = 0.0
var _clip: String = ""
var _model: Node3D
## O copo que o barman seca; nas compras ele fica de mãos livres.
var _glass: Node3D
var _skeleton: Skeleton3D
var _player: AnimationPlayer
var _in_hand: Array[Node3D] = []
var _bar_time: float = 0.0
## Para onde ele olha quando tem confusão, e por quanto tempo ainda.
var _look_at: Vector3 = Vector3.ZERO
var _look_left: float = 0.0
## Onde o acontecimento quer o corpo. Fora da tela a malha não é mexida: só quando ela volta.
var _body: Transform3D


func _ready() -> void:
	_model = MODEL.instantiate() as Node3D
	_model.transform = _at_seat()
	add_child(_model)
	_skeleton = _model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	_player = _model.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	_dress(tag.left(1).to_int())
	var phase: float = float(tag.hash() % 1000) / 1000.0
	_clip = CLIPS[activity]
	if activity == Activity.TALK and phase > 0.5:
		_clip = "sit_listen"
	for clip: String in _player.get_animation_list():
		var once: bool = clip in GESTURES
		_player.get_animation(clip).loop_mode = (
			Animation.LOOP_NONE if once else Animation.LOOP_LINEAR
		)
	_player.playback_default_blend_time = FADE * 0.6
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	# Cada um dá o passo num quadro diferente, para o custo não cair todo no mesmo.
	_owed = phase * CALM_STEP
	_player.play(_clip)
	if _plays_music():
		_player.speed_scale = MUSIC_PACE
	_player.advance(0.0)
	_build_props()
	if not _plays_music():
		_player.seek(phase * _player.current_animation_length, true)
	if seated:
		_place("bar_stool" if seat_lift > 0.0 else "stool")
	if solid:
		_block()
	if activity != Activity.BARTEND:
		add_to_group(ShopFront.CROWD)


## Comemora por alguns segundos.
func cheer(seconds: float) -> void:
	toasted.emit(seconds)
	applaud(seconds)


## O mesmo, só ele. Quem está no meio de um acontecimento não larga o que faz.
func applaud(seconds: float) -> void:
	if is_busy:
		return
	_cheer_left = seconds
	_player.play("sit_cheer" if seated else "cheer", FADE)


## Vira para olhar a confusão em `point` por alguns segundos.
func watch(point: Vector3, seconds: float) -> void:
	if is_busy or _plays_music():
		return
	_look_at = point
	_look_left = seconds
	if _cheer_left <= 0.0:
		_player.play(_idle_clip(), FADE)


## O lugar dele, na altura do assento.
func seat_point() -> Vector3:
	return global_position + Vector3.UP * seat_lift


func plays() -> bool:
	return _plays_music()


## Para onde o corpo olha agora.
func body_ahead() -> Vector3:
	return (_body if is_busy else _model.global_transform).basis.z.normalized()


## Onde estão os pés dele agora, no lugar ou andando.
func body_point() -> Vector3:
	return _body.origin if is_busy else _model.global_position


func bone_point(bone: String) -> Vector3:
	var pose: Transform3D = _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))
	return _skeleton.global_transform * pose.origin


func clip_seconds(clip: String) -> float:
	return _player.get_animation(clip).length


## Um acontecimento assume o corpo. Só `leave_event` devolve.
func join_event() -> void:
	_body = _model.global_transform
	is_busy = true
	_cheer_left = 0.0
	_look_left = 0.0
	_player.clear_queue()


func leave_event() -> void:
	is_busy = false
	set_hands(true)
	_model.transform = _at_seat()
	_player.play(_clip, FADE)


## Um quadro do acontecimento: `step` segundos do clipe, com o corpo em `at`, virado para `yaw`.
func play_part(clip: String, step: float, at: Vector3, yaw: float) -> void:
	var turn: Basis = Basis(Vector3.UP, yaw + PI).scaled(Vector3.ONE * MODEL_SCALE)
	var body: Transform3D = Transform3D(turn, at)
	if not body.is_equal_approx(_body):
		_body = body
		if _model.visible:
			_model.global_transform = body
	if _player.assigned_animation != clip:
		_player.play(clip, FADE * 0.7)
		_owed = 0.0
	_owed += step
	if clip in CALM and _owed < CALM_STEP:
		return
	if on_screen and not is_away:
		_player.advance(_owed)
		_owed = 0.0


## O corpo anda sem ninguém ver.
func drift(at: Vector3) -> void:
	_body.origin = at


func _show_body() -> void:
	if _model == null:
		return
	var shows: bool = on_screen and not is_away and not is_hidden
	if shows and is_busy:
		_model.global_transform = _body
	_model.visible = shows


## O copo ou o charuto some da mão de quem se levanta.
func set_hands(full: bool) -> void:
	for piece: Node3D in _in_hand:
		piece.visible = full


## Outro agente ocupa este lugar.
func become(new_tag: String) -> void:
	tag = new_tag
	_dress(tag.left(1).to_int())


## Faz um gesto e volta ao que estava fazendo.
func act(clip: String) -> void:
	_cheer_left = 0.0
	_player.clear_queue()
	_player.stop(true)
	_player.play(clip, FADE * 0.5)
	_player.queue(_clip)


## O que ele faz quando não está fazendo nada em especial.
func rest(clip: String) -> void:
	_clip = clip
	if _glass:
		_glass.visible = clip == "bartend"
	_player.clear_queue()
	_player.play(clip, FADE)


func _process(delta: float) -> void:
	if is_busy or is_away:
		return
	_animate(delta)
	_look(delta)
	if _cheer_left <= 0.0:
		return
	_cheer_left -= delta
	if _cheer_left <= 0.0:
		_player.play(_idle_clip(), FADE)


func _idle_clip() -> String:
	if _look_left <= 0.0:
		return _clip
	return "sit_watch" if seated else "stand"


## Vira o corpo no banco, sem sair dele, e volta quando perde a graça.
func _look(delta: float) -> void:
	var home: float = PI
	if _look_left > 0.0:
		_look_left -= delta
		var way: Vector3 = to_local(_look_at)
		home += clampf(atan2(-way.x, -way.z), -LOOK_AROUND, LOOK_AROUND)
		if _look_left <= 0.0 and _cheer_left <= 0.0:
			_player.play(_clip, FADE)
	elif is_zero_approx(angle_difference(_model.rotation.y, PI)):
		return
	_model.rotation.y = lerp_angle(_model.rotation.y, home, 1.0 - exp(-5.0 * delta))


func _hush() -> void:
	if is_hushed:
		_bar_time = _player.current_animation_position
		_player.play("sit_watch" if activity in [Activity.PIANO, Activity.DRUMS] else "stand", FADE)
		return
	_player.play(_clip, FADE)
	_player.seek(_bar_time)


func _at_seat() -> Transform3D:
	var turn: Basis = Basis(Vector3.UP, PI).scaled(Vector3.ONE * MODEL_SCALE)
	return Transform3D(turn, Vector3.UP * seat_lift)


func _animate(delta: float) -> void:
	_owed += delta
	if not on_screen or (_owed < CALM_STEP and _player.current_animation in CALM):
		return
	_player.advance(_owed)
	_owed = 0.0


func _plays_music() -> bool:
	return activity in [Activity.PIANO, Activity.BASS, Activity.DRUMS, Activity.SAX]


func _dress(number: int) -> void:
	for node: Node in _model.find_children("*", "MeshInstance3D", true, false):
		var paint: Texture2D = load(SKINS[number]) as Texture2D if SKINS.has(number) else null
		BodySkin.wear(node as MeshInstance3D, Color.WHITE, paint)


func _build_props() -> void:
	match activity:
		Activity.DRINK:
			_in_hand.append(_hold("R_Hand", "glass"))
		Activity.SMOKE:
			var cigar: Node3D = _hold("R_Hand", "cigar")
			_in_hand.append(cigar)
			var smoke: CPUParticles3D = _smoke()
			smoke.position.z = -0.09
			cigar.add_child(smoke)
		Activity.BARTEND:
			_glass = _hold("L_Hand", "glass")
		Activity.PIANO:
			_place("piano", Vector3(0.0, 0.0, -0.24))
		Activity.BASS:
			_place("bass", Vector3(0.0, 0.0, -0.24)).rotation.z = 0.2
		Activity.DRUMS:
			_place("drums", Vector3(0.0, 0.0, -0.2))
			_hold("R_Hand", "stick")
			_hold("L_Hand", "stick")
		Activity.SAX:
			_wear("Spine02", "sax", Vector3(0.0, 0.32, -0.3))


func _prop(prop: String) -> Node3D:
	return (load(PROPS % prop) as PackedScene).instantiate() as Node3D


func _place(prop: String, at: Vector3 = Vector3.ZERO) -> Node3D:
	var node: Node3D = _prop(prop)
	node.position = at
	add_child(node)
	return node


func _attach(bone: String) -> BoneAttachment3D:
	var joint: BoneAttachment3D = BoneAttachment3D.new()
	joint.bone_name = bone
	_skeleton.add_child(joint)
	return joint


## As peças já estão em metros; o corpo é aumentado, então a mão desfaz a escala.
func _hold(bone: String, prop: String) -> Node3D:
	var node: Node3D = _prop(prop)
	node.transform = Transform3D(GRIP_BASIS.scaled(Vector3.ONE / MODEL_SCALE), GRIP)
	_attach(bone).add_child(node)
	return node


## Preso ao corpo: `at` é o lugar visto do agente, na primeira pose.
func _wear(bone: String, prop: String, at: Vector3) -> void:
	var node: Node3D = _prop(prop)
	var pose: Transform3D = _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))
	var joint: Transform3D = _skeleton.global_transform * pose
	node.transform = joint.affine_inverse() * (global_transform * Transform3D(Basis(), at))
	_attach(bone).add_child(node)


## Poucas partículas, que sobem devagar e somem.
func _smoke() -> CPUParticles3D:
	var puff: CPUParticles3D = CPUParticles3D.new()
	Puff.dress(puff, 0.17, SMOKE)
	puff.amount = 6
	puff.lifetime = 2.4
	puff.preprocess = 2.4
	puff.direction = Vector3.UP
	puff.spread = 12.0
	puff.gravity = Vector3.ZERO
	puff.initial_velocity_min = 0.35
	puff.initial_velocity_max = 0.5
	var curve: Curve = Curve.new()
	curve.add_point(Vector2(0.0, 0.25))
	curve.add_point(Vector2(1.0, 1.0))
	puff.scale_amount_curve = curve
	return puff


## Ninguém atravessa um cliente.
func _block() -> void:
	var shape: CollisionShape3D = CollisionShape3D.new()
	var box: BoxShape3D = BoxShape3D.new()
	box.size = Vector3(0.8, 1.4, 0.8)
	shape.shape = box
	shape.position.y = 0.7
	var body: StaticBody3D = StaticBody3D.new()
	body.add_child(shape)
	add_child(body)
