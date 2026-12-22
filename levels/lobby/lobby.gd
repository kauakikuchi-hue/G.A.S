class_name Lobby
extends Node3D
## Clube de jazz onde os agentes esperam a próxima missão. Aqui ninguém luta.

const HOLD_FRAMES: int = 24
const LAST_NUMBER: int = 5
const PROMOTION_DELAY: float = 0.9
const CHEER_SECONDS: float = 2.5
const COMBAT_NODES: Array[String] = ["Attack", "Shot", "Gas", "AimMarker"]

var _lockers: ShopStand
var _board: ShopStand
## Letra nova que ainda não apareceu na placa.
var _pending_letter: String = ""
var _sfx: AudioStreamPlayer = AudioStreamPlayer.new()

@onready var _player: AgentCube = $Player
@onready var _money: Label = $Hud/Money
@onready var _team: Label = $Hud/Team
@onready var _music: AudioStreamPlayer3D = $Music


func _ready() -> void:
	if get_tree().current_scene == self:
		Session.resume(_player.gas.settings)
	Session.restore(_player)
	for id: String in COMBAT_NODES:
		_player.get_node(id).process_mode = Node.PROCESS_MODE_DISABLED
	(_player.get_node("AimMarker") as Node3D).visible = false
	# O som é ouvido de onde o agente está, não da câmera.
	var ears: AudioListener3D = AudioListener3D.new()
	_player.add_child(ears)
	ears.make_current()
	_play_music()
	_board = _stand($MissionSpot, "")
	_board.triggered.connect(_start_mission)
	_lockers = _stand($LockerSpot, "")
	_lockers.triggered.connect(_next_number)
	_update_lockers()
	_sfx.stream = SfxSynth.make_fanfare()
	_sfx.volume_db = -6.0
	add_child(_sfx)
	_show_old_letter()
	_update_board()
	# A promoção já foi mostrada: reabrir o jogo não a repete.
	if get_tree().current_scene == self:
		Session.save()


func _process(_delta: float) -> void:
	_money.text = "$ %d" % _player.wallet.money


func _play_music() -> void:
	var stream: AudioStreamWAV = _music.stream as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = int(stream.get_length() * stream.mix_rate)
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
	_lockers.set_title("VESTIÁRIO\nvirar %d" % _next_of(_player.number()))


## A placa chega com o grau antigo e troca na frente do jogador.
func _show_old_letter() -> void:
	var old: String = Session.take_promotion()
	if old.is_empty():
		return
	_pending_letter = _player.tag.right(1)
	_player.become("%d%s" % [_player.number(), old])
	get_tree().create_timer(PROMOTION_DELAY).timeout.connect(promote)


## Mostra a promoção que estiver esperando.
func promote() -> void:
	if _pending_letter.is_empty():
		return
	_player.become("%d%s" % [_player.number(), _pending_letter])
	_team.text = "EQUIPE %s" % _pending_letter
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
	var title: String = "MISSÃO %s  $ %d" % [grade.letter, grade.reward]
	if not grade.goal().is_empty():
		title += "\n" + grade.goal()
	_board.set_title(title)


func _start_mission() -> void:
	promote()
	Session.travel(self, _player, Session.MISSION)
