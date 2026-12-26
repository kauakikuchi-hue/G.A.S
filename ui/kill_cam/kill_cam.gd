class_name KillCam
extends CanvasLayer
## A morte do agente como espetáculo, em três tempos: o susto, o golpe e a piada que sobra.
## Quem morre atua a cena inteira num clipe só (KillVictim); aqui ficam os outros atores, a câmera e
## o que voa, nos mesmos quadros. Com menos gore, saem as entranhas e entram estrelas e fumaça.

signal finished

const FRAMES: int = 244
const SKIP_AFTER: int = 25
## Quadros de tela abrindo e fechando em círculo.
const IRIS_FRAMES: int = 16
## A pausa do golpe, e o meio passo logo antes dele.
const HOLD: int = 7
const SLOW: int = 7
const CARD_AT: int = 170
const STAR: Color = Color(0.95, 0.93, 0.97)
const ALERT: Color = Color(0.95, 0.14, 0.22)

## Quadro em que o golpe chega.
const IMPACT: Dictionary[AttackData.Death, int] = {
	AttackData.Death.BITE: 46,
	AttackData.Death.FLAT: 50,
	AttackData.Death.HOLE: 40,
	AttackData.Death.SWALLOW: 48,
	AttackData.Death.ZAP: 30,
	AttackData.Death.FRIEND: 40,
}
## O laudo.
const CARDS: Dictionary[AttackData.Death, String] = {
	AttackData.Death.BITE: "PERDEU A CABEÇA",
	AttackData.Death.FLAT: "VIROU PANQUECA",
	AttackData.Death.HOLE: "FICOU AREJADO",
	AttackData.Death.SWALLOW: "VIROU ALMOÇO",
	AttackData.Death.ZAP: "PASSOU DO PONTO",
	AttackData.Death.FRIEND: "FOGO AMIGO",
}

## Quando a morte seria igual à anterior, o mesmo mutante mata de outro jeito.
const OTHER_WAY: Dictionary[AttackData.Death, AttackData.Death] = {
	AttackData.Death.BITE: AttackData.Death.SWALLOW,
	AttackData.Death.SWALLOW: AttackData.Death.BITE,
	AttackData.Death.FLAT: AttackData.Death.SWALLOW,
	AttackData.Death.HOLE: AttackData.Death.BITE,
	AttackData.Death.ZAP: AttackData.Death.HOLE,
}
## A atuação de cada morte. A do Meteoro não tem cena: a queda dele no mapa já é uma.
const CLIPS: Dictionary[AttackData.Death, StringName] = {
	AttackData.Death.BITE: &"bite",
	AttackData.Death.FLAT: &"crush",
	AttackData.Death.HOLE: &"hole",
	AttackData.Death.SWALLOW: &"swallow",
	AttackData.Death.ZAP: &"shock",
	AttackData.Death.FRIEND: &"betrayed",
}
## Quem mata quando a cena não sabe quem foi.
const KILLERS: Dictionary[AttackData.Death, String] = {
	AttackData.Death.BITE: "res://enemies/models/investida.glb",
	AttackData.Death.FLAT: "res://enemies/models/tanque.glb",
	AttackData.Death.HOLE: "res://enemies/models/atirador.glb",
	AttackData.Death.SWALLOW: "res://enemies/models/devorador.glb",
}
## Altura e comprimento máximos de quem mata, para a cabeça não sair do quadro.
const KILLER_SIZE: Vector2 = Vector2(1.6, 2.1)
const CRUSHER_SIZE: Vector2 = Vector2(1.95, 3.0)
const EATER_SIZE: Vector2 = Vector2(1.75, 2.8)
## Virado para a câmera, um pouco de lado.
const TO_CAMERA: float = 0.4 - PI * 0.5
## Um clarão a cada 24 quadros: 2,5 por segundo. Acima de 3, o risco é de convulsão.
const FLASH_FRAMES: int = 24
## A cabeça cuspida volta quicando até os pés do dono, leva o chute e para de frente para nós:
## o quadro em que cada pulo acaba, onde e a altura dele.
const SPIT_AT: int = 112
const SPIT_FROM: Vector3 = Vector3(3.1, 1.15, 0.3)
const HOP_END: Array[int] = [126, 137, 145, 153, 171, 180, 186]
const HOP_TO: Array[Vector3] = [
	Vector3(1.75, 0.25, 0.3),
	Vector3(1.1, 0.25, 0.3),
	Vector3(0.78, 0.25, 0.28),
	Vector3(0.55, 0.25, 0.28),
	Vector3(0.0, 0.25, 0.62),
	Vector3(-0.16, 0.25, 0.68),
	Vector3(-0.2, 0.25, 0.7),
]
const HOP_UP: Array[float] = [0.35, 0.3, 0.09, 0.0, 0.8, 0.12, 0.02]
const KICKED_AT: int = 153
## As goladas: quando começa cada uma e quanto do corpo sobra para fora depois dela.
const GULPS: Array[int] = [64, 80, 96, 108]
const LEFT_OUT: Array[float] = [0.53, 0.42, 0.27, 0.13, 0.0]
## De pé, com o corpo já desmanchando.
const ASH_AT: int = 150
const ASH_FRAMES: float = 24.0
## Só o esqueleto, ainda de pé, até ele perceber.
const COLLAPSE_AT: int = 186
## O espinho sai da fera e chega na barriga em cinco quadros.
const SPIKE_FLIGHT: int = 5
const SPIKES: Array[int] = [40, 88]

static var _last: int = -1

var style: AttackData.Death = AttackData.Death.BITE
## Quem matou, com o corpo dele; nulo usa o corpo padrão deste jeito de morrer.
var culprit: EnemyStats
var calm: bool = false
## Número e placa de quem morreu.
var victim: int = 1
var tag: String = ""

## Quadros de verdade e quadros da cena: a pausa e o meio passo só seguram a cena.
var _age: int = 0
var _frame: int = 0
var _hold: int = 0
var _stage: KillStage
var _gore: KillGore
var _body: KillVictim
var _beast: KillBeast
var _friend: KillVictim
## A cabeça solta, o coração e o que mais a câmera precisa achar no fim.
var _head: Node3D
var _heart: Node3D
var _arm: Node3D
var _shadow: MeshInstance3D
var _ash: Node3D
var _eyes: Array[Node3D] = []
var _spikes: Array[Node3D] = []
var _spike_way: Vector3 = Vector3.ZERO
var _alert: Label3D = Label3D.new()
var _hit: AudioStreamPlayer = AudioStreamPlayer.new()
var _noise: AudioStreamPlayer = AudioStreamPlayer.new()


static func play(
	on: Node, how: AttackData.Death, by: EnemyStats = null, who: String = "1F"
) -> KillCam:
	var cam: KillCam = KillCam.new()
	cam.style = pick(how, by != null)
	cam.culprit = by
	cam.tag = who
	cam.victim = who.left(1).to_int()
	cam.calm = GameSettings.value("less_gore")
	on.add_child(cam)
	return cam


static func has_scene(how: AttackData.Death) -> bool:
	return CLIPS.has(how)


## Nunca duas mortes iguais seguidas, desde que haja um mutante para mudar de ideia.
static func pick(how: AttackData.Death, has_culprit: bool) -> AttackData.Death:
	var chosen: AttackData.Death = how
	if how == _last and has_culprit:
		chosen = OTHER_WAY.get(how, how)
	_last = chosen
	return chosen


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_stage = KillStage.on(self, KillStage.TINTS[int(style) % KillStage.TINTS.size()])
	_gore = KillGore.new(_stage)
	_body = KillVictim.new(_stage, victim, CLIPS[style])
	_add_alert()
	Sfx.dress(_hit, &"tear", -2.0)
	Sfx.dress(_noise, &"roar", -4.0)
	add_child(_hit)
	add_child(_noise)
	_set_up()


func _physics_process(_delta: float) -> void:
	_age += 1
	var held: bool = _hold > 0
	_hold = maxi(_hold - 1, 0)
	var before: int = IMPACT[style] - _frame
	var slow: bool = before > 0 and before <= SLOW and _age % 2 == 0
	if not held and not slow:
		_frame += 1
		_body.step(_frame)
		_startle()
		_act()
		if _beast:
			_beast.step()
	_stage.step(held)
	if not held:
		_gore.step(_stage.eye())
	_close_in()
	if _age >= CARD_AT:
		_stage.stamp(("%s: %s" % [tag, CARDS[style]]) if tag else CARDS[style], _age - CARD_AT)
	if _age == CARD_AT + 6:
		Sfx.once(self, &"slam", -8.0)
		_stage.shake(0.05)
	var skip: bool = (
		not Online.on() and Input.is_action_just_pressed("attack") and _age > SKIP_AFTER
	)
	if _age >= FRAMES or skip:
		finished.emit()
		queue_free()


func _set_up() -> void:
	match style:
		AttackData.Death.BITE:
			_add_beast(KILLER_SIZE).loop(&"walk", 1.7)
			_noise.pitch_scale = 1.5
		AttackData.Death.FLAT:
			_add_beast(CRUSHER_SIZE).swing(&"slam", IMPACT[style], 50)
			_beast.rotation.y = TO_CAMERA
			_noise.pitch_scale = 0.6
			_add_shadow()
		AttackData.Death.HOLE:
			_add_beast(KILLER_SIZE).loop(&"walk", 1.2)
		AttackData.Death.SWALLOW:
			_add_beast(EATER_SIZE).loop(&"walk", 1.5)
		AttackData.Death.ZAP:
			if culprit:
				_add_beast(KILLER_SIZE).swing(&"cast", IMPACT[style], 60)
				_beast.position = Vector3(-1.9, 0.0, -0.4)
		AttackData.Death.FRIEND:
			# O colega nunca é o próprio morto.
			_friend = KillVictim.new(_stage, 4 if victim != 4 else 1, &"culprit")
			_friend.place(Vector3(-1.75, 0.0, 0.0), PI * 0.5)
			_friend.hold_pistol()
			_stage.look(Vector3(-0.7, 1.15, 5.4), Vector3(-0.75, 0.75, 0.0))


func _act() -> void:
	match style:
		AttackData.Death.BITE:
			_act_bite()
		AttackData.Death.FLAT:
			_act_flat()
		AttackData.Death.HOLE:
			_act_hole()
		AttackData.Death.SWALLOW:
			_act_swallow()
		AttackData.Death.ZAP:
			_act_zap()
		AttackData.Death.FRIEND:
			_act_friend()


## O susto: a exclamação em cima da cabeça, e a câmera chega perto.
func _startle() -> void:
	var from: int = IMPACT[style] - 21
	var t: float = clampf((_frame - from) / 10.0, 0.0, 1.0)
	_alert.visible = _frame >= from and _frame < IMPACT[style] - 2
	if not _alert.visible:
		return
	# Estoura maior e assenta.
	_alert.scale = Vector3.ONE * lerpf(0.3, 1.0, minf(t * 2.0, 1.0)) * (1.0 + 0.3 * sin(t * PI))
	_alert.position = _body.head() + Vector3.UP * 0.5
	if _frame == from:
		Sfx.once(self, &"warn_shot", -10.0)
		if style != AttackData.Death.FRIEND:
			_stage.look(Vector3(-0.25, 1.25, 4.8), Vector3(-0.3, 0.92, 0.0))


## A tela abre e fecha em círculo; no fim, em volta da piada.
func _close_in() -> void:
	var left: int = FRAMES - _age
	_stage.open_iris(minf(_age, left) / float(IRIS_FRAMES))
	if left > IRIS_FRAMES + 2:
		return
	var goal: Vector3 = _body.head()
	if _head:
		goal = _head.global_position
	elif _arm:
		goal = _body.spot("R_Hand", KillVictim.PALM)
	elif _ash:
		goal = Vector3(0.0, 0.2, 0.2)
	_stage.focus_iris(goal)


## A fera leva a cabeça. O corpo rodopia, procura por ela, corre e tropeça nela.
func _act_bite() -> void:
	var fall: int = IMPACT[style]
	var bitten: Vector3 = Vector3(0.0, KillVictim.NECK.y * KillVictim.SCALE + 0.14, 0.02)
	# De lado o bastante para se ver a boca abrir.
	_beast.rotation.y = -0.4
	var lunge: Vector3 = bitten - Basis(Vector3.UP, -0.4) * _beast.mouth
	if _frame <= 22:
		_beast.position = Vector3(lerpf(-4.4, -2.2, _frame / 22.0), 0.0, 0.0)
	elif _frame <= fall:
		# Recua antes do bote e sai do chão no fim dele.
		var back: float = smoothstep(22.0, 38.0, _frame)
		var leap: float = pow(clampf((_frame - 39) / float(fall - 39), 0.0, 1.0), 1.4)
		_beast.position = Vector3(-2.2 - 0.18 * back, 0.0, 0.0).lerp(lunge, leap)
	else:
		_beast.position = _arc(lunge, Vector3(lunge.x + 1.7, 0.0, 0.1), 0.25, fall, fall + 14)
		if _frame > fall + 14:
			_beast.position.x += (_frame - fall - 14) * 0.12
			_beast.position.y = 0.1 * absf(sin(_frame * 0.3))
	if _frame == 22:
		_beast.swing(&"pounce", fall - 22, 34)
		_noise.play()
	if _frame == fall:
		_head = _body.loose_head(bitten)
		if not calm:
			_body.open_neck()
		_bang(bitten, 1.0, Vector3(0.9, 0.7, 0.1))
	if _frame == fall + 14:
		_beast.thump(0.2)
		_stage.dust(_beast.position, 7)
		_stage.look(Vector3(0.1, 1.35, 5.3), Vector3(0.1, 0.62, 0.0))
	if _head:
		_move_head()
	if _frame > fall + 4 and _frame < 150 and _frame % 9 == 0:
		_leak(_body.neck(), Vector3(0.0, 1.0, 0.1))
	if _frame in [124, 131, 139, 146]:
		_stage.dust(_body.belly() * Vector3(1.0, 0.0, 1.0), 3)
	if _frame == 146:
		_stage.look(Vector3(0.45, 1.0, 4.5), Vector3(0.5, 0.42, 0.1))
	if _frame == 161:
		_thud(_body.belly(), 1.0)
		if not calm:
			# Com o tombo, o resto escorrega pelo pescoço.
			var rope: KillGuts = _gore.guts(_body.neck(), Vector3(0.05, 0.03, 0.02), 24)
			rope.hang_on(_body.pin(KillVictim.NECK_BONE, KillVictim.NECK), Vector3.ZERO)
			_gore.toss(KillGore.MEAT, _body.neck(), Vector3(0.05, 0.05, 0.02))
	if _frame == 172:
		_thud(_body.belly(), 0.35)


## Na boca da fera até ela sair de cena; depois, cuspida de volta aos pulos.
func _move_head() -> void:
	if _frame < SPIT_AT:
		_head.position = _beast.mouth_at()
		_head.rotation = Vector3(0.0, 0.5, -0.9 + 0.12 * sin(_frame * 0.9))
		return
	if _frame == SPIT_AT:
		_noise.pitch_scale = 0.7
		_noise.play()
		_head.rotation = Vector3.ZERO
	var hop: int = 0
	while hop < HOP_END.size() - 1 and _frame > HOP_END[hop]:
		hop += 1
	var start: int = SPIT_AT if hop == 0 else HOP_END[hop - 1]
	var from: Vector3 = SPIT_FROM if hop == 0 else HOP_TO[hop - 1]
	var before: float = _head.position.x
	_head.position = _arc(from, HOP_TO[hop], HOP_UP[hop], start, HOP_END[hop])
	if _frame < KICKED_AT:
		# Rola o tanto que anda.
		_head.rotation.z -= (_head.position.x - before) / KillVictim.HEAD_ROUND
	else:
		var t: float = smoothstep(KICKED_AT, HOP_END[5], _frame)
		var nod: float = 0.16 * exp(-(_frame - HOP_END[5]) * 0.12) * sin(_frame * 0.5)
		_head.rotation = Vector3(0.0, 0.35, 0.3 + nod * float(t >= 1.0) + (1.0 - t) * TAU * 1.5)
	if _frame == KICKED_AT:
		_knock(1.5, -2.0)
	if _frame in HOP_END and HOP_UP[HOP_END.find(_frame)] > 0.05:
		_knock(1.2, -8.0)
		_stage.dust(_head.position + Vector3.DOWN * 0.25, 4)
		if not calm:
			_gore.splat(_head.position, 0.6)


## A sombra cresce, a fera cai em cima. Sobra um braço, que bate no chão pedindo para parar.
func _act_flat() -> void:
	var fall: int = IMPACT[style]
	var home: Vector3 = Vector3(0.2, 0.1, -0.42)
	_grow_shadow(smoothstep(12.0, fall, _frame) * float(_frame < 150))
	if _frame <= fall:
		var t: float = clampf((_frame - fall + 9) / 9.0, 0.0, 1.0)
		_beast.position = home + Vector3.UP * 5.5 * (1.0 - t)
	if _frame == fall:
		_noise.play()
		_body.squash(Vector3(1.3, 0.14, 1.3))
		_arm = _body.free_arm()
		_arm.scale = Vector3.ONE * 1.3
		_beast.thump(0.42)
		_bang(Vector3(0.0, 0.15, 0.3), 1.6, Vector3(0.0, 0.7, 0.3))
		_squeeze_out()
		_stage.dust(Vector3(0.0, 0.1, 0.4), 14)
		_stage.shake(0.24)
		_stage.look(Vector3(0.0, 1.6, 5.8), Vector3(0.0, 0.85, 0.0))
	if _frame == 72:
		_stage.look(Vector3(-0.5, 1.15, 4.4), Vector3(-0.3, 0.55, 0.0))
	if _frame in [88, 102, 116]:
		# Cada tapa no chão levanta a sua poeirinha.
		_knock(1.6, -8.0)
		_stage.dust(_body.spot("R_Hand", KillVictim.PALM), 4)
	if _frame == 142:
		_thud(_body.spot("R_Hand", KillVictim.PALM), 0.3)
		_beast.thump(0.16)
	if _frame >= 148:
		_leave_the_flat(home)
	if _frame == 150:
		_stage.look(Vector3(0.0, 3.7, 3.2), Vector3(0.0, 0.0, -0.05))


## Quem esmagou vai embora aos pulos.
func _leave_the_flat(home: Vector3) -> void:
	if _frame == 148:
		_beast.thump(-0.14)
	var landing: Vector3 = Vector3(2.3, 0.0, -0.6)
	_beast.position = _arc(home, landing, 0.9, 148, 164)
	if _frame > 164:
		_beast.position = _arc(landing, Vector3(5.0, 0.0, -0.9), 0.7, 164, 180)
	_beast.rotation.y = lerpf(TO_CAMERA, 0.0, smoothstep(148.0, 158.0, _frame))
	if _frame == 164:
		_beast.thump(0.25)
		_thud(landing, 0.5)


## Sai pelos lados tudo o que não coube.
func _squeeze_out() -> void:
	if calm:
		return
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = Vector3(0.45 * side, 0.12, 0.3)
		_gore.guts(at, Vector3(0.06 * side, 0.055, 0.02), 22)
		_gore.toss(KillGore.FEMUR, at, Vector3(0.017 * side, 0.1, 0.012))
		_gore.splat(Vector3(0.75 * side, 0.0, 0.25), 1.5)
	_gore.splat(Vector3(0.0, 0.0, 0.45), 1.9)
	_gore.pool(Vector3(0.0, 0.0, -0.25), 3.4)
	_gore.toss(KillGore.RIBS, Vector3(-0.3, 0.2, 0.3), Vector3(-0.026, 0.1, 0.006))
	_gore.toss(KillGore.SKULL, Vector3(0.3, 0.2, 0.3), Vector3(0.028, 0.11, 0.004))


## Um espinho atravessa a barriga. O segundo passa pelo buraco; o alívio dura pouco.
func _act_hole() -> void:
	var post: Vector3 = Vector3(-1.75, 0.0, -1.5)
	_beast.position = post + Vector3(-2.4, 0.0, -0.6) * (1.0 - smoothstep(0.0, 18.0, _frame))
	_beast.rotation.y = -0.62
	for i: int in SPIKES.size():
		_fly_spike(i)
	if _frame == 18:
		_beast.swing(_strike(), SPIKES[0] - SPIKE_FLIGHT - 18, 26)
	if _frame == 62:
		_beast.swing(_strike(), SPIKES[1] - SPIKE_FLIGHT - 62, 30)
	if _frame == SPIKES[0]:
		_pierce()
	if _frame == 60:
		_stage.look(Vector3(0.45, 1.0, 3.6), Vector3(0.28, 0.6, 0.0))
	if _frame > 60 and _frame < 150 and _frame % 16 == 0:
		_leak(_body.belly(), Vector3(0.0, -0.4, 0.6))
	if _frame == SPIKES[1] + 2:
		_stage.shake(0.03)
	if _frame == 146:
		_stage.look(Vector3(0.35, 1.1, 4.7), Vector3(0.45, 0.42, 0.1))
	if _frame == 152:
		_thud(_body.belly() * Vector3(1.0, 0.0, 1.0), 0.45)
	if _frame == 169:
		_thud(_body.belly(), 1.0)
	if _frame == 178:
		_beast.loop(&"roar", 0.5)
		_noise.pitch_scale = 1.6
		_noise.play()


## Sai da boca da fera, passa pela barriga na hora certa e segue em frente até sumir.
func _fly_spike(index: int) -> void:
	var age: int = _frame - SPIKES[index] + SPIKE_FLIGHT
	if age < 0 or age > 20:
		return
	if age == 0:
		var made: Node3D = _make_spike()
		made.position = _beast.mouth_at()
		_spike_way = (_body.belly() - made.position) / SPIKE_FLIGHT
		made.quaternion = Quaternion(Vector3.UP, _spike_way.normalized())
		_spikes.append(made)
		_beast.thump(-0.08)
		Sfx.once(self, &"swing", -4.0)
		return
	_spikes[index].position += _spike_way
	_spikes[index].visible = age < 20
	if not calm and index == 0 and age > SPIKE_FLIGHT and age < SPIKE_FLIGHT + 5:
		_gore.spurt(_spikes[0].position, _spike_way, 4)


func _pierce() -> void:
	_bang(_body.belly(), 1.0, Vector3(0.8, 0.35, 0.7))
	var at: Vector3 = KillVictim.BELLY
	_body.open_belly(Vector2(at.x, at.y), 0.075, not calm)
	if calm:
		return
	var belly: Vector3 = _body.belly()
	var rope: KillGuts = _gore.guts(belly, Vector3(0.02, 0.045, 0.05), 24)
	rope.hang_on(_body.pin(KillVictim.BELLY_BONE, KillVictim.BELLY), Vector3.ZERO)
	_gore.toss(KillGore.SPINE, belly, Vector3(0.045, 0.09, 0.016))
	_gore.toss(KillGore.MEAT, belly, Vector3(0.07, 0.06, 0.01))


func _make_spike() -> Node3D:
	var cone: CylinderMesh = CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.06
	cone.height = 0.75
	cone.radial_segments = 7
	var node: MeshInstance3D = MeshInstance3D.new()
	node.mesh = cone
	node.material_override = KillGore.flesh(KillGore.IVORY, 0.0 if calm else 0.35, 0.5)
	_stage.add_child(node)
	return node


## Engolido de cabeça: as pernas esperneiam para fora e somem aos trancos. Sobra um arroto.
func _act_swallow() -> void:
	var fall: int = IMPACT[style]
	var bite: Vector3 = Vector3(-_beast.mouth.x + 0.05, 0.0, 0.0)
	if _frame <= 30:
		_beast.position = Vector3(lerpf(-4.8, bite.x - 0.75, sin(_frame / 30.0 * PI * 0.5)), 0, 0)
	elif _frame <= fall:
		_beast.rotation.y = -0.4 * smoothstep(30.0, 44.0, _frame)
		# Ergue-se por cima dele antes de fechar a boca.
		var rise: float = smoothstep(30.0, 42.0, _frame)
		var snap: float = clampf((_frame - 43) / 5.0, 0.0, 1.0)
		_beast.position = Vector3(bite.x - 0.75, 0.0, 0.0).lerp(bite, snap * snap)
		_beast.rotation.z = 0.3 * rise - 0.55 * snap
	if _frame == 28:
		_beast.swing(&"lunge", fall - 28, 30)
	if _frame == fall:
		_noise.play()
		_bang(Vector3(0.0, 0.85, 0.1), 0.9, Vector3(0.9, 0.5, 0.2))
		_body.high.visible = false
		_beast.thump(0.2)
		_stage.look(Vector3(0.0, 1.5, 6.3), Vector3(-0.3, 1.1, 0.0))
	if _frame > fall:
		_swallow_down()
		_spit_bones()
	if _frame == 142:
		_beast.loop(&"idle", 0.8)
		_noise.pitch_scale = 0.45
		_noise.play()
		_stage.shake(0.1)
		var mouth: Vector3 = _throat()
		_stage.cloud(mouth, 8, Color(0.55, 0.27, 0.78, 0.85))
		_head = _body.loose_head(mouth)
		_stage.throw(_head, Vector3(0.034, 0.05, 0.01))
	if _frame == 152:
		_stage.look(Vector3(0.6, 1.1, 5.2), Vector3(0.45, 0.7, 0.0))


## A cabeça da fera para o alto, e o corpo entrando por ela a cada golada.
func _swallow_down() -> void:
	var out: float = LEFT_OUT[0]
	var jerk: float = 0.0
	for i: int in GULPS.size():
		var t: float = clampf((_frame - GULPS[i]) / 7.0, 0.0, 1.0)
		out -= (LEFT_OUT[i] - LEFT_OUT[i + 1]) * smoothstep(0.0, 1.0, t)
		jerk += sin(t * PI) * 0.16
		if _frame == GULPS[i]:
			_beast.thump(-0.12)
			_beast.bulk += 0.035
			_knock(0.8 + 0.1 * i, -3.0)
	var up: float = smoothstep(48.0, 60.0, _frame) - smoothstep(118.0, 126.0, _frame)
	# Toma ar antes de arrotar.
	var breath: float = smoothstep(134.0, 141.0, _frame) - smoothstep(141.0, 144.0, _frame) * 1.5
	breath += 0.5 * smoothstep(146.0, 156.0, _frame)
	_beast.rotation.z = -0.25 * (1.0 - smoothstep(48.0, 54.0, _frame)) + 0.8 * up + jerk
	_beast.rotation.z += 0.3 * breath
	_beast.position.x = lerpf(_beast.position.x, -_beast.mouth.x * 0.62, 0.08)
	_body.low.visible = out > 0.01
	_body.swallow_to(out)
	# Os pés para fora da boca, para onde ela aponta, e o corte bem na entrada.
	var way: Vector3 = (_beast.basis.x.normalized() + Vector3.UP * 0.5 * up).normalized()
	var front: Vector3 = (Vector3.BACK - way * way.z).normalized()
	_body.low.basis = Basis((-way).cross(front), -way, front)
	_body.low.position = _beast.mouth_at() + way * (out - 0.03) * KillVictim.SCALE
	if _frame > 118 and _frame < 134 and _frame % 7 == 0:
		_beast.thump(0.09 if _frame % 14 == 0 else -0.09)


## Mastiga de boca aberta: o que não desce volta.
func _spit_bones() -> void:
	if not _frame in [118, 124, 130, 142]:
		return
	_knock(1.3, -4.0)
	if calm:
		return
	var mouth: Vector3 = _throat()
	_gore.spurt(mouth, Vector3(0.8, 0.5, 0.4), 7)
	match _frame:
		118:
			_gore.toss(KillGore.FEMUR, mouth, Vector3(0.012, 0.07, 0.016))
		124:
			_gore.toss(KillGore.FEMUR, mouth, Vector3(0.03, 0.06, 0.022))
		130:
			_gore.guts(mouth, Vector3(0.03, 0.03, 0.02), 18)
		142:
			_gore.toss(KillGore.RIBS, mouth, Vector3(0.0, 0.075, 0.02))


## O que volta sai do meio da boca aberta, não do lábio de cima.
func _throat() -> Vector3:
	return _beast.mouth_at() + _beast.basis.x.normalized() * 0.42 + Vector3(0.0, -0.24, 0.15)


## Choque: treme em X, mostra o esqueleto, cai duro de pé e só então se desmancha.
func _act_zap() -> void:
	if _frame == IMPACT[style]:
		_stage.shake(0.12)
		_stage.punch()
		_stage.look(Vector3(0.0, 1.0, 3.9), Vector3(0.0, 0.75, 0.0))
	if _frame >= IMPACT[style] and _frame < 97:
		_shock()
	if _frame == 97:
		_body.xray(false)
		_body.burn(Color(0.05, 0.05, 0.05))
		_stage.cloud(Vector3(0.0, 0.9, 0.1), 9, Color(0.25, 0.25, 0.27, 0.9))
		_add_eyes()
	if _frame == 101:
		_thud(Vector3(0.0, 0.0, 0.1), 0.4)
	for eye: Node3D in _eyes:
		# Duas piscadas secas, e uma para a câmera.
		var shut: bool = (
			_frame in range(110, 115) or _frame in range(119, 123) or _frame in range(178, 182)
		)
		eye.scale = Vector3(1.0, 0.12 if shut else 1.0, 0.6)
		# Sem a máscara, assentam nas órbitas do crânio.
		var sunk: float = float(not calm) * smoothstep(ASH_AT, ASH_AT + 12, _frame)
		eye.position = Vector3(0.0, 0.034, -0.012) * sunk
	if _frame == ASH_AT:
		_fall_to_ash()
	if _frame == COLLAPSE_AT:
		_collapse()
	if _frame > ASH_AT:
		var t: float = clampf((_frame - ASH_AT) / ASH_FRAMES, 0.0, 1.0)
		_body.crumble(t)
		_ash.scale = Vector3(5.4, 2.1, 4.2) * maxf(sqrt(t), 0.01)
		if _frame % 5 == 0 and t < 1.0:
			var at: Vector3 = Vector3(0.12 * sin(_frame), 1.1 * (1.0 - t) + 0.1, 0.15)
			_stage.cloud(at, 3, Color(0.12, 0.12, 0.13, 0.7), 0.5)


## Clarão, raio e esqueleto no mesmo ritmo seguro.
func _shock() -> void:
	var lit: bool = _frame % FLASH_FRAMES < FLASH_FRAMES / 2
	_body.burn(Color(3.0, 3.4, 4.0) if lit and calm else Color(0.15, 0.2, 0.3))
	_body.xray(lit and not calm)
	if _frame % 16 == 0:
		_knock(2.0, -2.0)
	if _frame % FLASH_FRAMES == 0:
		var at: Vector3 = Vector3(0.12 * sin(_frame * 1.7), 2.1, -0.15)
		_stage.show_fx(FxArt.BOLT, at, 2.6, Color(0.75, 0.92, 1.0), 14.0, Vector3.ZERO)


## A cinza escorre e deixa o esqueleto de pé, com os olhos no lugar.
func _fall_to_ash() -> void:
	_stage.look(Vector3(0.0, 1.05, 4.1), Vector3(0.0, 0.52, 0.0))
	_knock(0.5, -2.0)
	_ash = KillGore.piece(KillGore.MEAT)
	(_ash as MeshInstance3D).material_override = KillGore.flesh(Color(0.13, 0.13, 0.14), 0.0, 0.0)
	_ash.position.z = 0.05
	_stage.add_child(_ash)
	if not calm:
		_body.bare_bones(true)


## Sem nada que segure, tudo cai; os olhos por último.
func _collapse() -> void:
	_thud(Vector3(0.0, 0.0, 0.1), 0.4)
	_knock(1.7, -3.0)
	for eye: Node3D in _eyes:
		eye.reparent(_stage)
		eye.scale = Vector3.ONE
		eye.set_meta(KillStage.ROUND, 0.05)
		_stage.throw(eye, Vector3(signf(eye.position.x) * 0.01, 0.055, 0.016))
	_eyes.clear()
	if calm:
		return
	_body.bare_bones(false)
	for side: float in [-1.0, 1.0]:
		var leg: Vector3 = Vector3(0.14 * side, 0.3, 0.1)
		var arm: Vector3 = Vector3(0.36 * side, 0.7, 0.1)
		_gore.toss(KillGore.FEMUR, leg, Vector3(0.012 * side, 0.0, 0.014), 0.0)
		_gore.toss(KillGore.FEMUR, arm, Vector3(0.008 * side, 0.02, 0.004), 0.0)
	_gore.toss(KillGore.RIBS, Vector3(-0.02, 0.6, 0.02), Vector3(-0.014, 0.0, 0.004), 0.0).rotation = (
		Vector3.ZERO
	)
	_gore.toss(KillGore.SKULL, Vector3(0.0, 1.05, 0.05), Vector3(0.014, 0.03, 0.012), 0.0).rotation = (
		Vector3.ZERO
	)


## Foi um colega. A vítima aponta para ele e cai apontando; ele disfarça e sai de fininho.
func _act_friend() -> void:
	_friend.step(_frame)
	if _frame == IMPACT[style]:
		_shoot_friend()
	if _heart and _frame < 150:
		# Bate mais algumas vezes, cada vez mais devagar.
		var beat: float = maxf(sin(_frame * lerpf(0.5, 0.2, (_frame - 40) / 110.0)), 0.0)
		_heart.scale = Vector3.ONE * (1.35 + 0.3 * beat * (1.0 - (_frame - 40) / 110.0))
	if _frame == 60:
		_stage.look(Vector3(-0.75, 1.05, 4.7), Vector3(-0.72, 0.68, 0.0))
	if _frame == 113:
		_thud(_body.belly(), 1.0)
		_stage.look(Vector3(-0.65, 1.1, 5.0), Vector3(-0.7, 0.58, 0.0))
	if _frame == 121:
		_thud(_body.belly(), 0.3)
	if _frame == 147:
		_knock(1.3, -8.0)
		_stage.dust(_body.spot("R_Hand", KillVictim.PALM), 3)


func _shoot_friend() -> void:
	var chest: Vector3 = _body.spot(KillVictim.CHEST_BONE, KillVictim.CHEST)
	var muzzle: Vector3 = _friend.spot("R_Hand", KillVictim.PALM) + Vector3(0.24, 0.05, 0.05)
	_stage.show_fx(FxArt.GLINT, muzzle, 0.6, Color(1.0, 0.9, 0.86), 7.0, Vector3.ZERO)
	Sfx.once(self, &"pistol", -2.0)
	_bang(chest, 1.0, Vector3(1.0, 0.45, 0.2))
	_body.open_belly(Vector2(KillVictim.CHEST.x, KillVictim.CHEST.y), 0.055, not calm)
	if calm:
		return
	_heart = _gore.toss(KillGore.HEART, chest, Vector3(0.012, 0.09, 0.02), 0.25)
	_gore.toss(KillGore.RIBS, chest, Vector3(0.03, 0.075, -0.004)).scale *= 0.7
	_gore.toss(KillGore.MEAT, chest, Vector3(0.07, 0.06, 0.012))


## Golpe: pausa, tranco na câmera, som e o que espirra, na direção `way`.
func _bang(at: Vector3, power: float, way: Vector3) -> void:
	_knock(1.0, -2.0)
	_hold = HOLD
	_stage.shake(0.14)
	_stage.punch()
	if calm:
		_stage.cloud(at, 6, Color(0.93, 0.92, 0.96, 0.9))
		_stage.stars(at, int(9 * power), STAR)
		return
	_gore.burst(at, power, way)
	_gore.lens(3 if power > 1.0 else 2)


## Um corpo batendo no chão: som, tremor, poeira e a poça embaixo dele.
func _thud(at: Vector3, power: float) -> void:
	_knock(0.6 / maxf(sqrt(power), 0.5), lerpf(-10.0, -2.0, power))
	_stage.shake(0.07 * power)
	var ground: Vector3 = Vector3(at.x, 0.05, at.z + 0.1)
	_stage.dust(ground, 3 + int(7 * power))
	if power >= 1.0 and not calm:
		_gore.pool(ground, 1.9)


func _knock(pitch: float, volume: float) -> void:
	_hit.pitch_scale = pitch
	_hit.volume_db = volume
	_hit.play()


## O que continua vazando depois do golpe.
func _leak(at: Vector3, way: Vector3) -> void:
	if calm:
		_stage.stars(at, 2, STAR)
	else:
		_gore.spurt(at, way)


## Um pulo de um ponto a outro entre dois quadros, subindo `high`.
func _arc(from: Vector3, to: Vector3, high: float, start: int, end: int) -> Vector3:
	var t: float = clampf((_frame - start) / float(end - start), 0.0, 1.0)
	return from.lerp(to, t) + Vector3.UP * high * 4.0 * t * (1.0 - t)


func _add_alert() -> void:
	_alert.text = "!"
	_alert.font_size = 150
	_alert.outline_size = 34
	_alert.pixel_size = 0.0032
	_alert.modulate = ALERT
	_alert.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_alert.visible = false
	_stage.add_child(_alert)


## A sombra do que está caindo.
func _add_shadow() -> void:
	var disc: CylinderMesh = CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.material = GasFx.material(Color(0.0, 0.0, 0.0, 0.45))
	_shadow = MeshInstance3D.new()
	_shadow.mesh = disc
	_shadow.position.y = 0.01
	_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(_shadow)
	_grow_shadow(0.0)


func _grow_shadow(amount: float) -> void:
	_shadow.visible = amount > 0.0
	_shadow.scale = Vector3(1.3 * amount, 1.0, 0.8 * amount) + Vector3(0.001, 0.0, 0.001)


func _add_eyes() -> void:
	for side: float in [-1.0, 1.0]:
		var at: Vector3 = KillVictim.EYE * Vector3(side, 1.0, 1.0)
		var socket: Node3D = _body.pin(KillVictim.HEAD_BONE, at, 1)
		_eyes.append(_stage.ball(socket, 0.036, Vector3.ZERO, Color.WHITE))


## O culpado de verdade, ou o corpo padrão desta morte.
func _add_beast(room: Vector2) -> KillBeast:
	var scene: PackedScene = culprit.model if culprit else load(KILLERS[style]) as PackedScene
	_beast = KillBeast.new().setup(scene, room)
	_beast.position = Vector3(-4.8, 0.0, 0.0)
	_stage.add_child(_beast)
	return _beast


func _strike() -> StringName:
	return culprit.model_strike if culprit and culprit.model_strike else &"cast"
