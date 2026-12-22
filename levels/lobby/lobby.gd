class_name Lobby
extends Node3D
## Clube de jazz onde os agentes esperam a próxima missão. Aqui ninguém luta.

const HOLD_FRAMES: int = 24
const TRAIN_TURN: int = 80
const LAST_NUMBER: int = 5
const PROMOTION_DELAY: int = 54
const CHEER_SECONDS: float = 2.5
const COMBAT_NODES: Array[String] = ["Attack", "Shot", "Gas", "AimMarker"]

var _lockers: ShopStand
var _board: ShopStand
## Uma base por caminho do número atual.
var _path_stands: Array[ShopStand] = []
## Os atributos de base passam um a um na mesma base; quem pisa fica com o da vez.
var _training: ShopStand
var _train_index: int = 0
var _tree: SkillTree = SkillTree.load_tree()
## Uma base por equipamento.
var _gear_stands: Array[ShopStand] = []
var _gears: Array[GearData] = GearData.load_all()
var _path_text: Label = Label.new()
## Letra nova que ainda não apareceu na placa.
var _pending_letter: String = ""
var _promotion_left: int = 0
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _player: AgentCube = $Player
@onready var _money: Label = $Hud/Money
@onready var _team: Label = $Hud/Team
@onready var _music: AudioStreamPlayer3D = $Music


func _ready() -> void:
	if get_tree().current_scene == self:
		Session.resume(_player.gas.settings)
	Session.restore(_player)
	GameSettings.apply()
	add_child(GameMenu.new())
	Lobby.disarm(_player)
	add_child(LobbyParty.new().setup(_player))
	# O som é ouvido de onde o agente está, não da câmera.
	var ears: AudioListener3D = AudioListener3D.new()
	_player.add_child(ears)
	ears.make_current()
	_play_music()
	_board = _stand($MissionSpot, "")
	_board.triggered.connect(_start_mission)
	_lockers = _stand($LockerSpot, "")
	_lockers.triggered.connect(_next_number)
	for i: int in 3:
		var stand: ShopStand = _stand(get_node("PathSpot%d" % (i + 1)), "")
		stand.triggered.connect(_learn.bind(i))
		_path_stands.append(stand)
	_training = _stand($TrainSpot, "")
	_training.triggered.connect(_train)
	for i: int in _gears.size():
		var stand: ShopStand = _stand(get_node("GearSpot%d" % (i + 1)), "")
		stand.triggered.connect(_wear.bind(i))
		_gear_stands.append(stand)
	_make_path_text()
	_update_lockers()
	Sfx.dress(_sfx, &"fanfare", -6.0)
	add_child(_sfx)
	_show_old_letter()
	_update_board()
	if get_tree().current_scene == self and not GameTitle.shown:
		add_child(GameTitle.new().setup(_player))
	# A promoção já foi mostrada: reabrir o jogo não a repete.
	if get_tree().current_scene == self:
		Session.save()


## No clube ninguém bate, atira nem usa gás.
static func disarm(agent: AgentCube) -> void:
	for id: String in COMBAT_NODES:
		agent.get_node(id).process_mode = Node.PROCESS_MODE_DISABLED
	agent.steps.set_ground(&"step_wood")
	(agent.get_node("AimMarker") as Node3D).visible = false


func _physics_process(_delta: float) -> void:
	if SimClock.now() % TRAIN_TURN == 0 and not _training.is_near(0.3):
		_train_index = (_train_index + 1) % _tree.basics().size()
		_update_training()
	if _promotion_left > 0:
		_promotion_left -= 1
		if _promotion_left == 0:
			promote()


func _process(_delta: float) -> void:
	_money.text = "$ %d" % _player.wallet.money
	var text: String = ""
	var paths: Array[SkillPath] = _tree.of_number(_player.number())
	for i: int in _path_stands.size():
		if _path_stands[i].is_near():
			text = paths[i].effect
	if _training.is_near():
		text = _tree.basics()[_train_index].effect
	for i: int in _gear_stands.size():
		if _gear_stands[i].is_near():
			text = _gears[i].effect
	_path_text.text = text


func _play_music() -> void:
	_music.stream = Score.looping("res://audio/music/club.ogg")
	_music.play()


func _stand(spot: Node3D, title: String) -> ShopStand:
	var stand: ShopStand = ShopStand.new()
	stand.setup(_player, title, HOLD_FRAMES)
	spot.add_child(stand)
	return stand


func _next_of(number: int) -> int:
	return number % LAST_NUMBER + 1


func _next_number() -> void:
	Session.swap_number(_player, _next_of(_player.number()))
	if get_tree().current_scene == self:
		Session.save()
	_update_lockers()


func _update_lockers() -> void:
	var learned: SkillSet = _player.skills.learned
	var title: String = "VESTIÁRIO\nvirar %d" % _next_of(_player.number())
	if learned.points > 0:
		title += "\n%d ponto%s" % [learned.points, "s" if learned.points > 1 else ""]
	_lockers.set_title(title)
	var paths: Array[SkillPath] = _tree.of_number(_player.number())
	for i: int in _path_stands.size():
		_path_stands[i].set_title("%s\n%s" % [paths[i].display_name, _dots(paths[i])])
		_path_stands[i].enabled = learned.can_learn(paths[i])
	_update_training()
	_update_gear()


func _dots(path: SkillPath) -> String:
	var level: int = _player.skills.learned.level(path.id)
	return "●".repeat(level) + "○".repeat(path.values.size() - level)


func _update_training() -> void:
	var path: SkillPath = _tree.basics()[_train_index]
	_training.set_title("Treino: %s\n%s" % [path.display_name, _dots(path)])
	_training.enabled = _player.skills.learned.can_learn(path)


func _train() -> void:
	_learn_path(_tree.basics()[_train_index])


func _update_gear() -> void:
	for i: int in _gear_stands.size():
		var gear: GearData = _gears[i]
		var worn: bool = _player.skills.gear == gear.id
		var state: String = "$ %d" % gear.price
		if worn:
			state = "com o %d" % _player.number()
		elif Session.owns(gear.id):
			state = "vestir"
		_gear_stands[i].set_title("%s\n%s" % [gear.display_name, state])
		var can_pay: bool = Session.owns(gear.id) or _player.wallet.money >= gear.price
		_gear_stands[i].enabled = not worn and can_pay


func _wear(index: int) -> void:
	if not Session.wear(_player, _gears[index]):
		return
	Session.store(_player)
	if get_tree().current_scene == self:
		Session.save()
	_update_gear()
	HitSpark.spawn(self, _player.global_position + Vector3.UP * 0.9, ShopStand.TECH, 1.4)


func _learn(index: int) -> void:
	_learn_path(_tree.of_number(_player.number())[index])


func _learn_path(path: SkillPath) -> void:
	if not _player.skills.learned.learn(path):
		return
	Session.store(_player)
	if get_tree().current_scene == self:
		Session.save()
	_update_lockers()
	var above: Vector3 = _player.global_position + Vector3.UP * 0.9
	HitSpark.spawn(self, above, ShopStand.TECH, 1.4)


## O que o caminho faz, embaixo na tela, só perto da base dele.
func _make_path_text() -> void:
	_path_text.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_path_text.offset_top = -70.0
	_path_text.offset_bottom = -30.0
	_path_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_path_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_path_text.add_theme_font_size_override("font_size", 24)
	_path_text.add_theme_constant_override("outline_size", 8)
	_path_text.add_theme_color_override("font_outline_color", GasPanel.OUTLINE)
	$Hud.add_child(_path_text)


## A placa chega com o grau antigo e troca na frente do jogador.
func _show_old_letter() -> void:
	var old: String = Session.take_promotion()
	if old.is_empty():
		return
	_pending_letter = _player.tag.right(1)
	_player.become("%d%s" % [_player.number(), old])
	_promotion_left = PROMOTION_DELAY


## Mostra a promoção que estiver esperando.
func promote() -> void:
	if _pending_letter.is_empty():
		return
	_player.become("%d%s" % [_player.number(), _pending_letter])
	_team.text = "EQUIPE %s" % _pending_letter
	if _pending_letter == "A":
		_team.text = "ESQUADRÃO ALPHA"
	_pending_letter = ""
	_update_board()
	_sfx.play()
	var above: Vector3 = _player.global_position + Vector3.UP * 0.9
	HitSpark.spawn(self, above, ShopStand.NEUTRAL, 2.0)
	for patron: Node in $Patrons.get_children():
		(patron as Patron).cheer(CHEER_SECONDS)
	_team.pivot_offset = _team.size * 0.5
	_team.scale = Vector2.ONE * 1.8
	var tween: Tween = _team.create_tween()
	tween.tween_property(_team, "scale", Vector2.ONE, 0.35)
	tween.tween_interval(CHEER_SECONDS)
	tween.tween_callback(func() -> void: _team.text = "")


func _update_board() -> void:
	var grade: GradeData = GradeTable.load_table().of_tag(_player.tag)
	var title: String = (
		"%s  $ %d" % [MissionData.for_letter(grade.letter).display_name, grade.reward]
	)
	var goal: String = grade.goal(Session.streak())
	if not goal.is_empty():
		title += "\n" + goal
	_board.set_title(title)


func _start_mission() -> void:
	promote()
	Session.travel(self, _player, Session.MISSION)
